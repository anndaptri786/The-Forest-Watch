import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/server_status.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/settings_providers.dart';
import '../../../core/storage/settings_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../data/auth_providers.dart';
import 'auth_controller.dart';

/// Halaman login ranger — `POST /api/v1/auth/login` (badge_id + pin).
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _badgeController = TextEditingController(text: 'Andi Putra');
  final _pinController = TextEditingController(text: '456654');
  bool _submitting = false;

  @override
  void dispose() {
    _badgeController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(
            badgeId: _badgeController.text.trim(),
            pin: _pinController.text,
          );
      // Sukses: router otomatis mengalihkan ke beranda (status authenticated).
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _validateBadge(String? value) {
    final badge = value?.trim() ?? '';
    if (badge.isEmpty) return 'ID lencana wajib diisi.';
    if (badge.length < 3) return 'ID lencana minimal 3 karakter.';
    return null;
  }

  Future<void> _enterOfflineMode() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final ok = await ref
          .read(authControllerProvider.notifier)
          .enterOfflineMode();
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Belum ada data lapangan. Login sekali saat server posko aktif.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _editServer() async {
    final controller = TextEditingController(
      text: ref.read(effectiveBaseUrlProvider),
    );
    String? error;
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Alamat server posko'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Base URL',
              hintText: 'http://192.168.1.10:8081',
              errorText: error,
              helperText:
                  'Satu WiFi dengan PC server. Kosongkan untuk default.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text;
                final message = SettingsStore.validateBaseUrl(value);
                if (message != null) {
                  setDialogState(() => error = message);
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (saved == null || !mounted) return;
    await ref.read(baseUrlControllerProvider.notifier).update(saved);
    if (!mounted) return;
    ref.invalidate(serverStatusProvider);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Alamat server diperbarui.')));
  }

  String? _validatePin(String? value) {
    final pin = value ?? '';
    if (pin.isEmpty) return 'PIN wajib diisi.';
    if (pin.length < 4) return 'PIN minimal 4 digit.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            CleanHero(
              kind: CleanHeroKind.login,
              height: 300,
              centerContent: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CleanLogoTile(),
                  const SizedBox(height: 16),
                  Text(
                    'The Forest Watch',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.heroText,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 280,
                    child: Text(
                      'Pantau hotspot, lapor ground-check, tetap jalan '
                      'tanpa sinyal.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.heroSub,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Masuk sebagai ranger',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _badgeController,
                          decoration: const InputDecoration(
                            labelText: 'ID Lencana',
                            hintText: 'Nama akun, mis. Andi Putra',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: _validateBadge,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _pinController,
                          decoration: const InputDecoration(
                            labelText: 'PIN',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          obscureText: true,
                          validator: _validatePin,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 22),
                        FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text('Masuk'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () => context.push(AppRoutes.register),
                          child: const Text('Belum punya akun? Daftar'),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Akun demo — Admin: Admin / 123456 • '
                          'Operator: Anton Setia / 321123 • '
                          'Ranger: Andi Putra / 456654 • '
                          'Dummy: operator001 / 321321, ranger001 / 456456.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 20),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.dns_outlined),
                            title: const Text('Server posko'),
                            subtitle: Text(
                              ref.watch(effectiveBaseUrlProvider),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: TextButton(
                              onPressed: _submitting ? null : _editServer,
                              child: const Text('Atur'),
                            ),
                          ),
                        ),
                        if (ref.watch(cachedProfileProvider).value != null) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _submitting ? null : _enterOfflineMode,
                            icon: const Icon(Icons.terrain_outlined),
                            label: const Text('Masuk Mode Lapangan (offline)'),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Memakai data terakhir di perangkat tanpa koneksi '
                            'ke server posko.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
