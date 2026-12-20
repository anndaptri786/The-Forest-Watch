import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import 'auth_controller.dart';

/// Pendaftaran akun mandiri (Operator Pusdalops atau Ranger Lapangan).
///
/// Akun selalu masuk dengan status `pending` dan baru bisa dipakai masuk
/// setelah disetujui admin melalui halaman Kelola Akun.
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _badgeController = TextEditingController();
  final _nameController = TextEditingController();
  final _squadController = TextEditingController();
  final _baseCampController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();

  String _role = 'ranger';
  bool _submitting = false;
  bool _obscurePin = true;

  @override
  void dispose() {
    _badgeController.dispose();
    _nameController.dispose();
    _squadController.dispose();
    _baseCampController.dispose();
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _selectRole(String role) {
    if (_submitting || _role == role) return;
    setState(() {
      final previous = _role;
      _role = role;
      final squad = _squadController.text.trim();
      final camp = _baseCampController.text.trim();
      if (role == 'operator') {
        if (squad.isEmpty || squad == 'REGU-BARU') {
          _squadController.text = 'PUSDALOPS';
        }
        if (camp.isEmpty || camp == 'Posko belum ditentukan') {
          _baseCampController.text = 'Pusdalops Palangka Raya';
        }
      } else if (previous == 'operator') {
        if (squad == 'PUSDALOPS') _squadController.clear();
        if (camp == 'Pusdalops Palangka Raya') _baseCampController.clear();
      }
    });
  }

  String? _validateBadge(String? value) {
    final badge = (value ?? '').trim().toUpperCase();
    if (badge.isEmpty) return 'ID lencana wajib diisi.';
    if (badge.length < 3) return 'ID lencana minimal 3 karakter.';
    if (!RegExp(r"^[A-Za-z0-9 .'-]+$").hasMatch(badge)) {
      return 'Gunakan huruf, angka, spasi, titik, atau tanda hubung.';
    }
    return null;
  }

  String? _validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Nama lengkap wajib diisi.';
    if (name.length < 2) return 'Nama lengkap minimal 2 karakter.';
    return null;
  }

  String? _validatePin(String? value) {
    final pin = value ?? '';
    if (pin.isEmpty) return 'PIN wajib diisi.';
    if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) {
      return 'PIN harus 4–8 digit angka.';
    }
    return null;
  }

  String? _validateConfirm(String? value) {
    if ((value ?? '').isEmpty) return 'Konfirmasi PIN wajib diisi.';
    if (value != _pinController.text) return 'Konfirmasi PIN tidak cocok.';
    return null;
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final account = await ref
          .read(authControllerProvider.notifier)
          .register(
            badgeId: _badgeController.text.trim(),
            fullName: _nameController.text.trim(),
            role: _role,
            pin: _pinController.text,
            squadNumber: _squadController.text.trim(),
            baseCamp: _baseCampController.text.trim(),
          );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.hourglass_top_rounded),
          title: const Text('Pendaftaran terkirim'),
          content: Text(
            'Akun ${account.badgeId} (${account.roleShortLabel}) menunggu '
            'persetujuan admin Pusdalops. Anda akan bisa masuk setelah '
            'akun disetujui.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Kembali ke Login'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.login);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pendaftaran gagal. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final isOperator = _role == 'operator';

    return Scaffold(
      body: Column(
        children: [
          const CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Daftar Akun',
            subtitle: 'Operator Pusdalops atau Ranger Lapangan',
            titleSize: 22,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Pilih peran', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      _RoleOption(
                        title: 'Ranger Lapangan',
                        subtitle:
                            'Cek hotspot, buat laporan ground-check, dan '
                            'kerjakan tugas dispatch.',
                        icon: Icons.hiking_rounded,
                        selected: !isOperator,
                        onTap: () => _selectRole('ranger'),
                      ),
                      const SizedBox(height: 8),
                      _RoleOption(
                        title: 'Operator Pusdalops',
                        subtitle:
                            'Pantau semua tugas & laporan, koordinasikan '
                            'dispatch dari Pusdalops.',
                        icon: Icons.support_agent_rounded,
                        selected: isOperator,
                        onTap: () => _selectRole('operator'),
                      ),
                      const SizedBox(height: 20),
                      Text('Data akun', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _badgeController,
                        decoration: const InputDecoration(
                          labelText: 'Nama akun (ID)',
                          hintText: 'Andi Putra',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        textCapitalization: TextCapitalization.words,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(40),
                        ],
                        textInputAction: TextInputAction.next,
                        validator: _validateBadge,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama lengkap',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: _validateName,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _squadController,
                        decoration: InputDecoration(
                          labelText: 'Regu',
                          hintText: isOperator
                              ? 'PUSDALOPS'
                              : 'REGU-CHARLIE-03',
                          prefixIcon: const Icon(Icons.groups_outlined),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _baseCampController,
                        decoration: InputDecoration(
                          labelText: 'Posko',
                          hintText: isOperator
                              ? 'Pusdalops Palangka Raya'
                              : 'Posko Sebangau Utara',
                          prefixIcon: const Icon(Icons.home_work_outlined),
                        ),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pinController,
                        decoration: InputDecoration(
                          labelText: 'PIN',
                          hintText: '4–8 digit angka',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscurePin
                                ? 'Tampilkan PIN'
                                : 'Sembunyikan PIN',
                            onPressed: () =>
                                setState(() => _obscurePin = !_obscurePin),
                            icon: Icon(
                              _obscurePin
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        keyboardType: TextInputType.number,
                        obscureText: _obscurePin,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(8),
                        ],
                        textInputAction: TextInputAction.next,
                        validator: _validatePin,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmController,
                        decoration: const InputDecoration(
                          labelText: 'Konfirmasi PIN',
                          prefixIcon: Icon(Icons.lock_reset_outlined),
                        ),
                        keyboardType: TextInputType.number,
                        obscureText: _obscurePin,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(8),
                        ],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        validator: _validateConfirm,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.brandSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              color: p.brandText,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Akun baru harus disetujui admin Pusdalops '
                                'sebelum bisa digunakan untuk masuk.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: p.brandText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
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
                            : const Text('Ajukan Pendaftaran'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.login);
                                }
                              },
                        child: const Text('Sudah punya akun? Masuk'),
                      ),
                    ],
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

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: selected ? p.brandSoft : p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? p.brandText : p.sep),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected ? p.surface : p.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: selected ? p.brandText : p.secondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: selected ? p.brandText : p.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? p.brandText : p.tertiary,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
