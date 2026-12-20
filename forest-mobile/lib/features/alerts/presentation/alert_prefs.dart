import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/settings_providers.dart';
import '../../home/domain/hotspot.dart';

/// Preferensi notifikasi insiden (F-09 + Fase 2).
class AlertPrefs {
  const AlertPrefs({required this.enabled, required this.minRisk});

  final bool enabled;
  final RiskLevel minRisk;

  /// True bila risiko lolos ambang preferensi dan notifikasi aktif.
  bool allows(RiskLevel risk) => enabled && _severity(risk) >= _severity(minRisk);

  static int _severity(RiskLevel risk) => switch (risk) {
        RiskLevel.critical => 3,
        RiskLevel.warning => 2,
        RiskLevel.low => 1,
      };
}

class AlertPrefsController extends Notifier<AlertPrefs> {
  @override
  AlertPrefs build() {
    final store = ref.watch(settingsStoreProvider);
    return AlertPrefs(
      enabled: store.notificationsEnabled,
      minRisk: _parse(store.notifyMinRisk),
    );
  }

  static RiskLevel _parse(String value) => switch (value) {
        'LOW' => RiskLevel.low,
        'WARNING' => RiskLevel.warning,
        _ => RiskLevel.critical,
      };

  Future<void> setEnabled(bool value) async {
    await ref.read(settingsStoreProvider).saveNotificationsEnabled(value);
    state = AlertPrefs(enabled: value, minRisk: state.minRisk);
  }

  Future<void> setMinRisk(RiskLevel value) async {
    await ref
        .read(settingsStoreProvider)
        .saveNotifyMinRisk(value.name.toUpperCase());
    state = AlertPrefs(enabled: state.enabled, minRisk: value);
  }
}

final alertPrefsProvider =
    NotifierProvider<AlertPrefsController, AlertPrefs>(AlertPrefsController.new);

String alertRiskLabel(RiskLevel risk) => switch (risk) {
      RiskLevel.critical => 'Kritis saja',
      RiskLevel.warning => 'Waspada ke atas',
      RiskLevel.low => 'Semua tingkat',
    };
