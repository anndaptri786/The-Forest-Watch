import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/alerts/presentation/alert_prefs.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/dispatch/data/dispatch_providers.dart';
import '../../features/dispatch/domain/dispatch_task.dart';
import '../../features/home/data/hotspots_providers.dart';
import '../../features/home/domain/hotspot.dart';
import '../../features/reports/presentation/reports_history_providers.dart';
import '../../features/sensors/data/sensors_providers.dart';
import '../notifications/notification_providers.dart';
import '../notifications/notification_service.dart';
import '../router/app_router.dart';
import '../utils/formatters.dart';
import 'alert_event.dart';
import 'realtime_providers.dart';

/// Menjembatani event realtime → notifikasi perangkat + penyegaran data UI.
///
/// Dipasang sekali di bawah `MaterialApp.router` (lihat `app.dart`) sehingga
/// tetap aktif di semua halaman.
class AlertLifecycle extends ConsumerStatefulWidget {
  const AlertLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AlertLifecycle> createState() => _AlertLifecycleState();
}

class _AlertLifecycleState extends ConsumerState<AlertLifecycle>
    with WidgetsBindingObserver {
  StreamSubscription<String>? _tapSubscription;
  bool _permissionRequested = false;
  String? _pendingRoute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final notifications = ref.read(notificationServiceProvider);
    _tapSubscription = notifications.taps.listen(_openRoute);
    final initial = notifications.initialRoute;
    if (initial != null && initial.isNotEmpty) {
      notifications.clearInitialRoute();
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRoute(initial));
    }
  }

  @override
  void dispose() {
    _tapSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Paksa koneksi realtime baru setelah aplikasi kembali ke foreground.
      ref.invalidate(alertSocketProvider);
      ref.invalidate(hotspotsProvider);
      ref.invalidate(dashboardSummaryProvider);
    }
  }

  void _openRoute(String route) {
    if (!mounted) return;
    if (ref.read(authControllerProvider).status !=
        AuthStatus.authenticated) {
      // Notifikasi bisa diluncurkan sebelum sesi selesai dipulihkan.
      _pendingRoute = route;
      return;
    }
    ref.read(routerProvider).go(route);
  }

  Future<void> _requestPermissionOnce() async {
    if (_permissionRequested) return;
    _permissionRequested = true;
    if (!ref.read(alertPrefsProvider).enabled) return;
    await ref.read(notificationServiceProvider).requestPermission();
  }

  void _handleEvent(AlertEvent event) {
    switch (event.type) {
      case 'hotspot.created':
        ref.invalidate(hotspotsProvider);
        ref.invalidate(dashboardSummaryProvider);
        _notifyHotspot(event);
        break;
      case 'dispatch.created':
      case 'dispatch.updated':
        ref.invalidate(dispatchListProvider);
        final task = event.dispatch;
        if (task != null) {
          ref.invalidate(dispatchDetailProvider(task.dispatchId));
        }
        if (event.type == 'dispatch.created') _notifyDispatch(task);
        break;
      case 'sensor.alert':
        ref.invalidate(sensorsProvider);
        final alert = event.sensorAlert;
        if (alert != null) {
          ref.invalidate(sensorDetailProvider(alert.sensor.sensorId));
        }
        _notifySensor(event);
        break;
      case 'report.created':
        ref.invalidate(reportsHistoryProvider);
        break;
      default:
        break;
    }
  }

  void _notifyHotspot(AlertEvent event) {
    final hotspot = event.hotspot;
    if (hotspot == null) return;
    if (!ref.read(alertPrefsProvider).allows(hotspot.riskLevel)) return;
    final area = hotspot.conservationArea ?? 'Di luar kawasan konservasi';
    _emergencyFeedback(hotspot.riskLevel);
    ref.read(notificationServiceProvider).show(
          title: '🔥 Hotspot ${_riskTitle(hotspot.riskLevel)} terdeteksi',
          body: '$area • ${AppFormatters.coordinate(hotspot.latitude, hotspot.longitude)}',
          route: AppRoutes.incidentDetail(hotspot.hotspotId),
        );
  }

  void _notifyDispatch(DispatchTask? task) {
    if (task == null) return;
    if (!ref.read(alertPrefsProvider).enabled) return;
    final current = ref.read(authControllerProvider).ranger;
    if (current == null || current.rangerId != task.rangerId) return;
    final deadline = task.deadlineAt == null
        ? ''
        : ' • deadline ${AppFormatters.timeId(task.deadlineAt!)}';
    _emergencyFeedback(task.priority);
    ref.read(notificationServiceProvider).show(
          title: '📋 Tugas baru: ${task.hotspotId}',
          body: 'Ground-check ${_riskTitle(task.priority)}$deadline',
          route: AppRoutes.dispatchDetail(task.dispatchId),
          channelId: NotificationChannels.dispatch,
        );
  }

  void _notifySensor(AlertEvent event) {
    final alert = event.sensorAlert;
    if (alert == null) return;
    if (!ref.read(alertPrefsProvider).enabled) return;
    final reading = alert.reading;
    final detail = reading == null
        ? alert.reasons.join(' · ')
        : 'Suhu ${reading.temperatureC.toStringAsFixed(1)}°C • '
            'PM2.5 ${reading.pm25Ugm3.toStringAsFixed(0)} µg/m³';
    _emergencyFeedback(RiskLevel.critical);
    ref.read(notificationServiceProvider).show(
          title: '🌡️ Sensor ${alert.sensor.name} memicu alert',
          body: detail,
          route: AppRoutes.sensorDetail(alert.sensor.sensorId),
          channelId: NotificationChannels.sensors,
        );
  }

  /// Audio/haptic darurat untuk peringatan KRITIS (Fase 2).
  ///
  /// Memakai suara sistem + getaran kuat; channel notifikasi Android juga
  /// memakai kategori alarm sehingga tetap berbunyi saat aplikasi background.
  void _emergencyFeedback(RiskLevel risk) {
    if (risk != RiskLevel.critical) return;
    unawaited(HapticFeedback.heavyImpact());
    unawaited(SystemSound.play(SystemSoundType.alert));
  }

  static String _riskTitle(RiskLevel risk) => switch (risk) {
        RiskLevel.critical => 'KRITIS',
        RiskLevel.warning => 'WASPADA',
        RiskLevel.low => 'PANTAU',
      };

  @override
  Widget build(BuildContext context) {
    ref.listen(realtimeAlertsProvider, (previous, next) {
      next.whenData(_handleEvent);
    });
    ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.authenticated) {
        _requestPermissionOnce();
        final pending = _pendingRoute;
        if (pending != null) {
          _pendingRoute = null;
          _openRoute(pending);
        }
      }
    });
    return widget.child;
  }
}
