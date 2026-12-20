import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../auth/presentation/auth_controller.dart';

/// Layar awal: menunggu bootstrap sesi, lalu redirect via router.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authControllerProvider.notifier).bootstrap();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CleanLogoTile(size: 76, radius: 20),
            const SizedBox(height: 18),
            Text('The Forest Watch', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Memuat sesi ranger...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.secondary,
              ),
            ),
            const SizedBox(height: 26),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
