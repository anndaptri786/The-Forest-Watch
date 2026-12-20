import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../data/accounts_providers.dart';
import '../domain/account.dart';

enum _AccountFilter {
  pending('menunggu'),
  active('aktif'),
  inactive('nonaktif');

  const _AccountFilter(this.label);

  final String label;

  bool matches(AccountRecord account) => switch (this) {
    _AccountFilter.pending => account.isPending,
    _AccountFilter.active => account.isActive,
    _AccountFilter.inactive => account.isInactive,
  };
}

/// Kelola Akun (khusus admin): setujui/tolak pendaftar, ubah peran,
/// nonaktifkan akun, reset PIN, dan buat akun baru langsung aktif.
class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key});

  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage> {
  _AccountFilter _filter = _AccountFilter.pending;
  final Set<String> _busyIds = <String>{};
  final Map<String, String> _pendingRoles = <String, String>{};

  Future<void> _refresh() async {
    ref.invalidate(accountsListProvider);
    await ref.read(accountsListProvider.future);
  }

  Future<void> _run(
    String accountId,
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_busyIds.contains(accountId)) return;
    setState(() => _busyIds.add(accountId));
    try {
      await action();
      ref.invalidate(accountsListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aksi akun gagal. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _busyIds.remove(accountId));
    }
  }

  Future<void> _approve(AccountRecord account) async {
    final api = ref.read(accountsApiProvider);
    final selectedRole = _pendingRoles[account.accountId] ?? account.role;
    await _run(account.accountId, () async {
      if (selectedRole != account.role) {
        await api.changeRole(account.accountId, selectedRole);
      }
      await api.approve(account.accountId);
    }, 'Akun ${account.fullName} disetujui.');
  }

  Future<void> _reject(AccountRecord account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak pendaftaran?'),
        content: Text(
          'Pendaftaran ${account.fullName} (${account.badgeId}) akan ditolak. '
          'Akun tidak dapat diaktifkan kembali dari aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.critFill,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      account.accountId,
      () => ref.read(accountsApiProvider).reject(account.accountId),
      'Pendaftaran ${account.fullName} ditolak.',
    );
  }

  Future<void> _changeRole(AccountRecord account, String newRole) async {
    final label = newRole == 'operator'
        ? 'Operator Pusdalops'
        : 'Ranger Lapangan';
    await _run(
      account.accountId,
      () =>
          ref.read(accountsApiProvider).changeRole(account.accountId, newRole),
      'Peran ${account.fullName} diubah menjadi $label.',
    );
  }

  Future<void> _resetPin(AccountRecord account) async {
    final pin = await showDialog<String>(
      context: context,
      builder: (_) => _ResetPinDialog(account: account),
    );
    if (pin == null || !mounted) return;
    await _run(
      account.accountId,
      () => ref.read(accountsApiProvider).resetPin(account.accountId, pin),
      'PIN ${account.fullName} berhasil direset.',
    );
  }

  Future<void> _deactivate(AccountRecord account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nonaktifkan akun?'),
        content: Text(
          '${account.fullName} (${account.badgeId}) tidak akan bisa masuk '
          'lagi. Riwayat laporan & tugas tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.critFill,
              foregroundColor: Colors.white,
            ),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      account.accountId,
      () => ref.read(accountsApiProvider).deactivate(account.accountId),
      'Akun ${account.fullName} dinonaktifkan.',
    );
  }

  Future<void> _openAccountActions(AccountRecord account) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final p = sheetContext.palette;
        final theme = Theme.of(sheetContext);
        final inactive = account.isInactive;
        final isAdmin = account.isAdmin;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.sep,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  account.fullName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${account.badgeId} • ${account.roleLabel}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (isAdmin)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'Akun admin utama adalah superuser. Akun ini tidak dapat '
                      'dinonaktifkan, diubah perannya, atau direset PIN-nya '
                      'dari aplikasi.',
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                else if (inactive)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      account.createdBy == 'self-register' &&
                              account.approvedAt == null
                          ? 'Pendaftaran akun ini ditolak atau sudah nonaktif. '
                                'Akun tidak dapat diaktifkan kembali dari aplikasi.'
                          : 'Akun ini sudah nonaktif dan tidak bisa masuk lagi.',
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                else ...[
                  _SheetAction(
                    icon: Icons.swap_horiz_rounded,
                    label: account.role == 'operator'
                        ? 'Ubah peran menjadi Ranger Lapangan'
                        : 'Ubah peran menjadi Operator Pusdalops',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _changeRole(
                        account,
                        account.role == 'operator' ? 'ranger' : 'operator',
                      );
                    },
                  ),
                  _SheetAction(
                    icon: Icons.lock_reset_rounded,
                    label: 'Reset PIN',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _resetPin(account);
                    },
                  ),
                  _SheetAction(
                    icon: Icons.block_outlined,
                    label: 'Nonaktifkan akun',
                    color: p.critText,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _deactivate(account);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _createAccount() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _CreateAccountSheet(),
    );
    if (created == true && mounted) {
      ref.invalidate(accountsListProvider);
      setState(() => _filter = _AccountFilter.active);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun baru dibuat dan langsung aktif.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accountsAsync = ref.watch(accountsListProvider);

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Kelola Akun',
            subtitle: 'Setujui pendaftar & atur peran tim',
            titleSize: 22,
            trailing: [
              TextButton(
                onPressed: _createAccount,
                style: TextButton.styleFrom(
                  foregroundColor: p.brandText,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Buat akun',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          Expanded(
            child: accountsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                message: error is ApiException
                    ? error.message
                    : 'Gagal memuat daftar akun.',
                onRetry: () => ref.invalidate(accountsListProvider),
              ),
              data: (accounts) {
                final filtered = accounts
                    .where((account) => _filter.matches(account))
                    .toList();
                return Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Row(
                        children: [
                          for (final filter in _AccountFilter.values) ...[
                            ChoiceChip(
                              label: Text(
                                '${accounts.where(filter.matches).length} '
                                '${filter.label}',
                              ),
                              selected: _filter == filter,
                              onSelected: (_) =>
                                  setState(() => _filter = filter),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: filtered.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  const SizedBox(height: 64),
                                  _EmptyState(filter: _filter),
                                ],
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  28,
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final account = filtered[index];
                                  return _AccountCard(
                                    account: account,
                                    busy: _busyIds.contains(account.accountId),
                                    selectedRole:
                                        _pendingRoles[account.accountId] ??
                                        account.role,
                                    onRoleChanged: (role) => setState(
                                      () => _pendingRoles[account.accountId] =
                                          role,
                                    ),
                                    onApprove: () => _approve(account),
                                    onReject: () => _reject(account),
                                    onOpenActions: () =>
                                        _openAccountActions(account),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.busy,
    required this.selectedRole,
    required this.onRoleChanged,
    required this.onApprove,
    required this.onReject,
    required this.onOpenActions,
  });

  final AccountRecord account;
  final bool busy;
  final String selectedRole;
  final ValueChanged<String> onRoleChanged;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onOpenActions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final roleColor = _roleForeground(context, account.role);
    final roleSoft = _roleBackground(context, account.role);
    final isPending = account.isPending;

    return Card(
      child: InkWell(
        onTap: busy || isPending ? null : onOpenActions,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InitialsAvatar(name: account.fullName, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.fullName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${account.badgeId} • ${account.squadNumber}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                        if (account.baseCamp.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            account.baseCamp,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: p.tertiary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SoftBadge(
                    label: account.roleShortLabel,
                    foreground: roleColor,
                    background: roleSoft,
                  ),
                ],
              ),
              if (isPending) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Text(
                  'Peran saat disetujui',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.labelColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _RoleChoiceChip(
                      label: 'Ranger',
                      selected: selectedRole == 'ranger',
                      onTap: busy ? null : () => onRoleChanged('ranger'),
                    ),
                    const SizedBox(width: 8),
                    _RoleChoiceChip(
                      label: 'Operator',
                      selected: selectedRole == 'operator',
                      onTap: busy ? null : () => onRoleChanged('operator'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy ? null : onReject,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.critText,
                          side: BorderSide(
                            color: p.critText.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: busy ? null : onApprove,
                        child: busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Setujui'),
                      ),
                    ),
                  ],
                ),
              ] else if (account.isInactive) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Nonaktif — tidak dapat masuk ke aplikasi.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleChoiceChip extends StatelessWidget {
  const _RoleChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: selected ? p.brandSoft : p.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: selected ? p.brandText : p.sep),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 14, color: p.brandText),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? p.brandText : p.secondary,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final foreground = color ?? p.text;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: foreground, size: 22),
      title: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _ResetPinDialog extends StatefulWidget {
  const _ResetPinDialog({required this.account});

  final AccountRecord account;

  @override
  State<_ResetPinDialog> createState() => _ResetPinDialogState();
}

class _ResetPinDialogState extends State<_ResetPinDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validatePin(String? value) {
    final pin = value ?? '';
    if (pin.isEmpty) return 'PIN baru wajib diisi.';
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset PIN'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${widget.account.fullName} • ${widget.account.badgeId}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pinController,
              autofocus: true,
              keyboardType: TextInputType.number,
              obscureText: true,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              decoration: const InputDecoration(labelText: 'PIN baru'),
              validator: _validatePin,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _confirmController,
              keyboardType: TextInputType.number,
              obscureText: true,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              decoration: const InputDecoration(labelText: 'Konfirmasi PIN'),
              validator: _validateConfirm,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            Navigator.of(context).pop(_pinController.text);
          },
          child: const Text('Simpan PIN'),
        ),
      ],
    );
  }
}

class _CreateAccountSheet extends ConsumerStatefulWidget {
  const _CreateAccountSheet();

  @override
  ConsumerState<_CreateAccountSheet> createState() =>
      _CreateAccountSheetState();
}

class _CreateAccountSheetState extends ConsumerState<_CreateAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _badgeController = TextEditingController();
  final _nameController = TextEditingController();
  final _squadController = TextEditingController();
  final _campController = TextEditingController();
  final _pinController = TextEditingController();
  String _role = 'operator';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _badgeController.dispose();
    _nameController.dispose();
    _squadController.dispose();
    _campController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _selectRole(String role) {
    if (_submitting) return;
    setState(() {
      _role = role;
      if (role == 'operator') {
        if (_squadController.text.trim().isEmpty) {
          _squadController.text = 'PUSDALOPS';
        }
        if (_campController.text.trim().isEmpty) {
          _campController.text = 'Pusdalops Palangka Raya';
        }
      } else {
        if (_squadController.text == 'PUSDALOPS') _squadController.clear();
        if (_campController.text == 'Pusdalops Palangka Raya') {
          _campController.clear();
        }
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting || _formKey.currentState?.validate() != true) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(accountsApiProvider)
          .create(
            badgeId: _badgeController.text.trim(),
            fullName: _nameController.text.trim(),
            role: _role,
            pin: _pinController.text,
            squadNumber: _squadController.text.trim(),
            baseCamp: _campController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Gagal membuat akun. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.sep,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Buat Akun Baru', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Akun yang dibuat admin langsung aktif dan bisa digunakan masuk.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _RoleChoiceChip(
                    label: 'Operator',
                    selected: _role == 'operator',
                    onTap: () => _selectRole('operator'),
                  ),
                  const SizedBox(width: 8),
                  _RoleChoiceChip(
                    label: 'Ranger',
                    selected: _role == 'ranger',
                    onTap: () => _selectRole('ranger'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _badgeController,
                decoration: InputDecoration(
                  labelText: 'Nama akun (ID)',
                  hintText: _role == 'operator' ? 'Anton Setia' : 'Andi Putra',
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
                textCapitalization: TextCapitalization.words,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(40),
                ],
                validator: (value) {
                  final badge = (value ?? '').trim();
                  if (badge.isEmpty) return 'Nama akun wajib diisi.';
                  if (badge.length < 3) return 'Nama akun minimal 3 karakter.';
                  if (!RegExp(r"^[A-Za-z0-9 .'-]+$").hasMatch(badge)) {
                    return 'Gunakan huruf, angka, spasi, titik, atau tanda hubung.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama lengkap',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.isEmpty) return 'Nama lengkap wajib diisi.';
                  if (name.length < 2) return 'Nama minimal 2 karakter.';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _squadController,
                      decoration: const InputDecoration(labelText: 'Regu'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _campController,
                      decoration: const InputDecoration(labelText: 'Posko'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _pinController,
                decoration: const InputDecoration(
                  labelText: 'PIN awal',
                  hintText: '4–8 digit angka',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(8),
                ],
                validator: (value) {
                  final pin = value ?? '';
                  if (pin.isEmpty) return 'PIN wajib diisi.';
                  if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) {
                    return 'PIN harus 4–8 digit angka.';
                  }
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    color: p.critText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Buat akun'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter});

  final _AccountFilter filter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, message) = switch (filter) {
      _AccountFilter.pending => (
        'Tidak ada pendaftar menunggu',
        'Pendaftaran operator atau ranger baru akan muncul di sini untuk '
            'disetujui atau ditolak.',
      ),
      _AccountFilter.active => (
        'Belum ada akun aktif',
        'Akun yang disetujui atau dibuat admin akan tampil di daftar ini.',
      ),
      _AccountFilter.inactive => (
        'Tidak ada akun nonaktif',
        'Akun yang ditolak atau dinonaktifkan akan tercatat di sini.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Icon(
            Icons.manage_accounts_outlined,
            size: 52,
            color: context.palette.tertiary,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 44, color: context.palette.tertiary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

Color _roleForeground(BuildContext context, String role) {
  final p = context.palette;
  return switch (role) {
    'admin' => p.onBrand,
    'operator' => p.infoText,
    _ => p.brandText,
  };
}

Color _roleBackground(BuildContext context, String role) {
  final p = context.palette;
  return switch (role) {
    'admin' => p.brand,
    'operator' => p.infoSoft,
    _ => p.brandSoft,
  };
}
