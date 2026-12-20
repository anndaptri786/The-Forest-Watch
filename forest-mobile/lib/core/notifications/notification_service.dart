import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../utils/app_logger.dart';

/// Saluran notifikasi Android (dipisah agar suara/prioritas bisa diatur).
abstract final class NotificationChannels {
  static const String alerts = 'forest_watch_alerts';
  static const String dispatch = 'forest_watch_dispatch';
  static const String sensors = 'forest_watch_sensors';
}

/// Notifikasi lokal perangkat untuk peringatan hotspot, tugas dispatch, dan
/// sensor IoT (Fase 2 — push notifications).
///
/// Backend belum punya push service (FCM/APNs); notifikasi dimunculkan dari
/// event realtime WebSocket atau polling, lalu tetap tampil di sistem operasi
/// walau aplikasi di latar belakang.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _taps = StreamController<String>.broadcast();

  bool _initialized = false;
  int _nextId = 1000;
  String? _initialRoute;

  /// Rute yang harus dibuka setelah aplikasi diluncurkan dari notifikasi.
  String? get initialRoute => _initialRoute;

  /// Stream rute hasil ketukan notifikasi saat aplikasi berjalan.
  Stream<String> get taps => _taps.stream;

  void clearInitialRoute() => _initialRoute = null;

  Future<void> initialize() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: android, iOS: darwin);

    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            _taps.add(payload);
          }
        },
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _initialRoute = launch?.notificationResponse?.payload;
      }
      _initialized = true;
    } catch (error) {
      AppLogger.log.w('Notification init failed: $error');
    }
  }

  /// Minta izin notifikasi (Android 13+ / iOS). True bila diizinkan.
  Future<bool> requestPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            true;
      }
    } catch (error) {
      AppLogger.log.w('Notification permission failed: $error');
    }
    return true;
  }

  Future<void> show({
    required String title,
    required String body,
    required String route,
    String channelId = NotificationChannels.alerts,
  }) async {
    if (!_initialized) return;
    final android = AndroidNotificationDetails(
      channelId,
      switch (channelId) {
        NotificationChannels.dispatch => 'Tugas Dispatch',
        NotificationChannels.sensors => 'Sensor IoT',
        _ => 'Peringatan Insiden',
      },
      channelDescription: switch (channelId) {
        NotificationChannels.dispatch => 'Penugasan ground-check dari Pusdalops',
        NotificationChannels.sensors => 'Anomali suhu/asap dari menara IoT',
        _ => 'Hotspot kebakaran hutan terdeteksi satelit',
      },
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      playSound: true,
      enableVibration: true,
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(android: android, iOS: ios);
    try {
      await _plugin.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails: details,
        payload: route,
      );
    } catch (error) {
      AppLogger.log.w('Notification show failed: $error');
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      AppLogger.log.w('Notification cancel failed: $error');
    }
  }
}
