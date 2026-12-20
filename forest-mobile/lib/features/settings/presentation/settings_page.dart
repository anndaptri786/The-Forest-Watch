import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/server_status.dart';
import '../../../core/notifications/notification_providers.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/local_data_service.dart';
import '../../../core/storage/settings_providers.dart';
import '../../../core/storage/settings_store.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../alerts/presentation/alert_prefs.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../home/domain/hotspot.dart';

/// Pengaturan aplikasi: tema, base URL server, versi, logout, dan hapus data.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _testingConnection = false;

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editBaseUrl() async {
    final store = ref.read(settingsStoreProvider);
    final controller = TextEditingController(text: store.baseUrl);
    String? errorText;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Base URL API'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alamat server yang dipakai seluruh permintaan aplikasi.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'URL lengkap',
                  hintText: 'http://192.168.1.10:8081',
                  prefixIcon: const Icon(Icons.link),
                  errorText: errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, '__reset__'),
              child: const Text('Kembalikan default'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final validation =
                    SettingsStore.validateBaseUrl(controller.text);
                if (validation != null) {
                  setDialogState(() => errorText = validation);
                  return;
                }
                Navigator.pop(dialogContext, controller.text);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || result == null) return;
    final controllerNotifier = ref.read(baseUrlControllerProvider.notifier);
    if (result == '__reset__') {
      await controllerNotifier.resetToDefault();
      if (!mounted) return;
      _snack('Base URL dikembalikan ke default.');
    } else {
      await controllerNotifier.update(result);
      if (!mounted) return;
      _snack('Base URL server diperbarui.');
    }
    // Status server akan diperiksa ulang oleh ServerModeLifecycle.
    ref.invalidate(serverStatusProvider);
  }

  Future<void> _testConnection() async {
    setState(() => _testingConnection = true);
    try {
      final response = await mapApiErrors(
        () => ref.read(dioProvider).get<dynamic>('/openapi.json'),
      );
      if (!mounted) return;
      _snack('Server terhubung (HTTP ${response.statusCode}).');
    } on ApiException catch (error) {
      if (!mounted) return;
      _snack(error.message);
    } catch (_) {
      if (!mounted) return;
      _snack('Tidak dapat menghubungi server.');
    } finally {
      if (mounted) setState(() => _testingConnection = false);
    }
  }

  Future<void> _confirmClearLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus data lokal?'),
        content: const Text(
          'Laporan yang belum terkirim, cache hotspot, dan foto lokal akan '
          'dihapus. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: dialogContext.palette.critText,
            ),
            child: const Text('Hapus data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final removed = await ref.read(localDataServiceProvider).clearLocalData();
      if (!mounted) return;
      _snack(
        removed > 0
            ? 'Data lokal dibersihkan ($removed item).'
            : 'Tidak ada data lokal untuk dihapus.',
      );
    } catch (_) {
      if (!mounted) return;
      _snack('Gagal menghapus data lokal.');
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari aplikasi?'),
        content: const Text(
          'Anda perlu masuk kembali dengan ID lencana dan PIN untuk '
          'melanjutkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authControllerProvider.notifier).signOut();
  }

  Future<void> _toggleNotifications(bool value) async {
    if (value) {
      final granted =
          await ref.read(notificationServiceProvider).requestPermission();
      if (!mounted) return;
      if (!granted) {
        _snack('Izin notifikasi ditolak. Aktifkan lewat pengaturan sistem.');
      }
    }
    await ref.read(alertPrefsProvider.notifier).setEnabled(value);
  }

  Future<void> _editRiskFilter() async {
    final current = ref.read(alertPrefsProvider).minRisk;
    final selected = await showDialog<RiskLevel>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batas risiko notifikasi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final risk in const [
              RiskLevel.critical,
              RiskLevel.warning,
              RiskLevel.low,
            ])
              ListTile(
                leading: Icon(
                  current == risk
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(alertRiskLabel(risk)),
                onTap: () => Navigator.pop(dialogContext, risk),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    await ref.read(alertPrefsProvider.notifier).setMinRisk(selected);
  }

  Future<void> _sendTestNotification() async {
    final granted =
        await ref.read(notificationServiceProvider).requestPermission();
    if (!mounted) return;
    if (!granted) {
      _snack('Izin notifikasi belum diberikan.');
      return;
    }
    await ref.read(notificationServiceProvider).show(
          title: '🔥 Notifikasi uji The Forest Watch',
          body: 'Jika Anda melihat ini, notifikasi perangkat sudah aktif.',
          route: AppRoutes.home,
          channelId: NotificationChannels.alerts,
        );
    if (!mounted) return;
    _snack('Notifikasi uji dikirim.');
  }

  @override
  Widget build(BuildContext context) {
    final baseUrl = ref.watch(baseUrlControllerProvider);
    final ranger = ref.watch(authControllerProvider).ranger;
    final online = ref.watch(connectivityStatusProvider).value;
    final server = ref.watch(serverStatusProvider);
    final alertPrefs = ref.watch(alertPrefsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final dark = themeMode == ThemeMode.dark;
    final p = context.palette;
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Pengaturan',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                const GroupLabel('Tampilan'),
                Card(
                  child: SwitchListTile(
                    key: const ValueKey('theme-mode-switch'),
                    secondary: Icon(
                      dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                    ),
                    title: const Text('Mode gelap'),
                    subtitle: Text(
                      dark
                          ? 'Aktif — tema gelap tersimpan di perangkat.'
                          : 'Nonaktif — tema terang tersimpan di perangkat.',
                    ),
                    value: dark,
                    onChanged: (value) =>
                        ref.read(themeModeProvider.notifier).setDark(value),
                  ),
                ),
                const GroupLabel('Server'),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.dns_outlined),
                    title: const Text('Base URL API'),
                    subtitle: Text(baseUrl),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: _editBaseUrl,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: _testingConnection
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering),
                    title: const Text('Uji koneksi server'),
                    subtitle: const Text(
                      'Memeriksa keterjangkauan API dari perangkat.',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _testingConnection ? null : _testConnection,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: Icon(
                      switch (server.mode) {
                        ServerMode.online => Icons.cloud_done_outlined,
                        ServerMode.offline => Icons.cloud_off,
                        ServerMode.checking => Icons.sync,
                      },
                      color: server.isOnline ? p.okFill : p.warnFill,
                    ),
                    title: const Text('Server posko'),
                    subtitle: Text(
                      switch (server.mode) {
                        ServerMode.online =>
                          'Terhubung — data server dipakai.',
                        ServerMode.offline =>
                          'Tidak terjangkau — Mode Lapangan (data lokal).',
                        ServerMode.checking => 'Memeriksa kesehatan server...',
                      },
                    ),
                    trailing: TextButton(
                      onPressed: () =>
                          ref.read(serverStatusProvider.notifier).checkNow(),
                      child: const Text('Periksa'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: Icon(
                      online == false
                          ? Icons.cloud_off
                          : Icons.cloud_done_outlined,
                      color: online == false ? p.warnFill : p.okFill,
                    ),
                    title: const Text('Status koneksi'),
                    subtitle: Text(
                      switch (online) {
                        true => 'Online',
                        false =>
                          'Offline — data disimpan dan dikirim otomatis.',
                        null => 'Memeriksa koneksi...',
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                  child: Text(
                    'Default: ${AppConfig.apiBaseUrl}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const GroupLabel('Notifikasi'),
                Card(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Notifikasi insiden'),
                    subtitle: const Text(
                      'Hotspot baru, tugas dispatch, dan alert sensor IoT.',
                    ),
                    value: alertPrefs.enabled,
                    onChanged: _toggleNotifications,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.filter_alt_outlined),
                    title: const Text('Batas risiko notifikasi'),
                    subtitle: Text(alertRiskLabel(alertPrefs.minRisk)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: alertPrefs.enabled ? _editRiskFilter : null,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.notification_add_outlined),
                    title: const Text('Kirim notifikasi uji'),
                    subtitle: const Text(
                      'Memastikan izin & saluran notifikasi perangkat '
                      'berfungsi.',
                    ),
                    onTap: _sendTestNotification,
                  ),
                ),
                const GroupLabel('Aplikasi'),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('Versi aplikasi'),
                    subtitle: const Text(
                      '${AppConfig.appVersion}+${AppConfig.appBuild}',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Ranger aktif'),
                    subtitle: Text(
                      ranger == null
                          ? 'Belum ada sesi'
                          : '${ranger.fullName} • ${ranger.badgeId}',
                    ),
                  ),
                ),
                const GroupLabel('Data & Sesi'),
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.delete_forever_outlined,
                      color: p.critText,
                    ),
                    title: const Text('Hapus data lokal'),
                    subtitle: const Text(
                      'Antrean laporan, cache hotspot, dan foto lokal.',
                    ),
                    onTap: _confirmClearLocalData,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Keluar'),
                    subtitle: const Text(
                      'Akhiri sesi ranger di perangkat ini.',
                    ),
                    onTap: _confirmSignOut,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
                  child: Text(
                    'Token sesi disimpan di secure storage perangkat. Data '
                    'laporan tetap tersimpan sampai dihapus atau tersinkron '
                    'ke server.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
