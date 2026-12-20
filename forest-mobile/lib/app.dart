import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/network/server_mode_lifecycle.dart';
import 'core/realtime/alert_lifecycle.dart';
import 'core/router/app_router.dart';
import 'core/storage/settings_providers.dart';
import 'core/sync/sync_lifecycle.dart';
import 'core/theme/app_theme.dart';

/// Root widget aplikasi.
class ForestWatchApp extends ConsumerWidget {
  const ForestWatchApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) => ServerModeLifecycle(
        child: AlertLifecycle(
          child: SyncLifecycle(
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
