import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../accounts/data/accounts_providers.dart';
import '../../auth/domain/ranger_profile.dart';
import '../../auth/presentation/auth_controller.dart';

/// Profil ranger yang sedang login + tombol keluar.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  void _openTab(BuildContext context, CleanTab tab) {
    switch (tab) {
      case CleanTab.home:
        context.go(AppRoutes.home);
      case CleanTab.report:
        context.push(AppRoutes.reportWizard);
      case CleanTab.dispatch:
        context.go(AppRoutes.dispatches);
      case CleanTab.profile:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final ranger = auth.ranger;
    final p = context.palette;
    final theme = Theme.of(context);
    final isAdmin = ranger?.isAdmin ?? false;
    final pendingAccounts = isAdmin
        ? ref.watch(pendingAccountsCountProvider)
        : 0;

    return Scaffold(
      body: Column(
        children: [
          CleanHero(
            kind: CleanHeroKind.profile,
            height: 190,
            title: ranger?.fullName ?? 'Profil Ranger',
            subtitle: ranger == null
                ? 'Belum ada sesi ranger'
                : auth.isLocalOnly
                ? '${ranger.roleLabel} • Mode Lapangan'
                : ranger.roleLabel,
            trailing: [
              IconButton(
                tooltip: 'Pengaturan',
                onPressed: () => context.push(AppRoutes.settings),
                icon: const Icon(Icons.settings_outlined, size: 22),
                color: p.heroText,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
              ),
              if (ranger != null) ...[
                const SizedBox(width: 10),
                InitialsAvatar(name: ranger.fullName),
              ],
            ],
          ),
          Expanded(
            child: ranger == null
                ? Center(
                    child: Text(
                      'Belum ada sesi ranger.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      if (isAdmin) ...[
                        Card(
                          child: ListTile(
                            onTap: () => context.push(AppRoutes.accounts),
                            leading: Icon(
                              Icons.manage_accounts_outlined,
                              color: p.brandText,
                            ),
                            title: const Text(
                              'Kelola Akun',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: const Text(
                              'Setujui pendaftar & atur peran tim',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (pendingAccounts > 0) ...[
                                  SoftBadge(
                                    label: '$pendingAccounts',
                                    foreground: p.critText,
                                    background: p.critSoft,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: p.tertiary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              _InfoTile(
                                icon: Icons.badge_outlined,
                                label: 'ID Lencana',
                                value: ranger.badgeId,
                              ),
                              const Divider(height: 1, indent: 56),
                              _InfoTile(
                                icon: Icons.groups_outlined,
                                label: 'Nomor Regu',
                                value: ranger.squadNumber,
                              ),
                              const Divider(height: 1, indent: 56),
                              _InfoTile(
                                icon: Icons.home_work_outlined,
                                label: 'Posko Induk',
                                value: ranger.baseCamp,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => context.go(AppRoutes.dispatches),
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Tugas Dispatch'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => context.push(AppRoutes.sensors),
                        icon: const Icon(Icons.sensors),
                        label: const Text('Sensor IoT'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => context.push(AppRoutes.settings),
                        icon: const Icon(Icons.settings_outlined),
                        label: const Text('Pengaturan Aplikasi'),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            ref.read(authControllerProvider.notifier).signOut(),
                        icon: const Icon(Icons.logout),
                        label: const Text('Keluar'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: CleanBottomNav(
        active: CleanTab.profile,
        role: ranger?.role ?? 'ranger',
        onTap: (tab) => _openTab(context, tab),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon),
      title: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: context.palette.secondary,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
