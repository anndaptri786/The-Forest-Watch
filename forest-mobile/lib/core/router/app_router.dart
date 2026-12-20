import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/accounts/presentation/accounts_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/dispatch/presentation/dispatch_detail_page.dart';
import '../../features/dispatch/presentation/dispatch_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/incidents/presentation/incident_detail_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/reporting/presentation/camera_capture_page.dart';
import '../../features/reporting/presentation/report_wizard_page.dart';
import '../../features/reports/presentation/report_detail_page.dart';
import '../../features/reports/presentation/reports_history_page.dart';
import '../../features/sensors/presentation/sensor_detail_page.dart';
import '../../features/sensors/presentation/sensors_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../theme/clean_ui.dart';

/// Path rute terpusat.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String accounts = '/accounts';
  static const String home = '/';
  static const String reportsHistory = '/reports';
  static const String reportWizard = '/report/new';
  static const String reportCamera = '/report/new/camera';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String dispatches = '/dispatches';
  static const String sensors = '/sensors';

  static String incidentDetail(String id) => '/incidents/$id';

  static String reportDetail(String clientId) => '/reports/$clientId';

  static String dispatchDetail(String id) => '/dispatches/$id';

  static String sensorDetail(String id) => '/sensors/$id';
}

/// Router go_router dengan penjaga autentikasi.
///
/// Router dibangun ulang saat status auth berubah sehingga redirect
/// selalu memakai status terbaru.
final routerProvider = Provider<GoRouter>((ref) {
  final authStatus = ref.watch(authControllerProvider).status;

  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isOnSplash = location == AppRoutes.splash;
      final isOnLogin = location == AppRoutes.login;
      final isOnRegister = location == AppRoutes.register;
      final isAuthEntry = isOnLogin || isOnRegister;

      switch (authStatus) {
        case AuthStatus.unknown:
          return isOnSplash ? null : AppRoutes.splash;
        case AuthStatus.unauthenticated:
          return isAuthEntry ? null : AppRoutes.login;
        case AuthStatus.authenticated:
          if (isAuthEntry || isOnSplash) return AppRoutes.home;
          return null;
      }
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginPage()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.accounts,
        builder: (_, _) => const AccountsPage(),
      ),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const HomePage()),
      GoRoute(
        path: '/incidents/:id',
        builder: (_, state) =>
            IncidentDetailPage(hotspotId: state.pathParameters['id'] ?? '-'),
      ),
      GoRoute(
        path: AppRoutes.reportsHistory,
        builder: (_, _) => const ReportsHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.dispatches,
        builder: (_, _) => const DispatchPage(),
      ),
      GoRoute(
        path: '/dispatches/:dispatchId',
        builder: (_, state) => DispatchDetailPage(
          dispatchId: state.pathParameters['dispatchId'] ?? '-',
        ),
      ),
      GoRoute(path: AppRoutes.sensors, builder: (_, _) => const SensorsPage()),
      GoRoute(
        path: '/sensors/:sensorId',
        builder: (_, state) =>
            SensorDetailPage(sensorId: state.pathParameters['sensorId'] ?? '-'),
      ),
      GoRoute(
        path: '/reports/:clientId',
        builder: (_, state) =>
            ReportDetailPage(clientId: state.pathParameters['clientId'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.reportWizard,
        builder: (_, state) =>
            ReportWizardPage(hotspotId: state.uri.queryParameters['hotspotId']),
      ),
      GoRoute(
        path: AppRoutes.reportCamera,
        builder: (_, _) => const CameraCapturePage(),
      ),
      GoRoute(path: AppRoutes.profile, builder: (_, _) => const ProfilePage()),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsPage(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Column(
        children: [
          const CleanHero(
            kind: CleanHeroKind.plain,
            showBack: true,
            title: 'Halaman tidak ditemukan',
            titleSize: 20,
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Rute "${state.uri}" tidak dikenal.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
});
