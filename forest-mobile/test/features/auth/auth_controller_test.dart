import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forest_watch/core/network/api_exception.dart';
import 'package:forest_watch/core/storage/token_storage.dart';
import 'package:forest_watch/features/auth/data/auth_api.dart';
import 'package:forest_watch/features/auth/data/auth_providers.dart';
import 'package:forest_watch/features/auth/data/auth_repository.dart';
import 'package:forest_watch/features/auth/domain/ranger_profile.dart';
import 'package:forest_watch/features/auth/presentation/auth_controller.dart';

const _ranger = RangerProfile(
  rangerId: 'RNG-042-KALBAR',
  badgeId: 'RNG-042-KALBAR',
  fullName: 'Budi Santoso',
  squadNumber: 'REGU-ALPHA-02',
  baseCamp: 'Posko Sebangau Selatan',
  role: 'ranger',
);

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({this.restored, this.loginFails = false})
      : super(api: AuthApi(Dio()), tokenStorage: TokenStorage());

  final RangerProfile? restored;
  final bool loginFails;

  @override
  Future<RangerProfile?> restoreSession() async => restored;

  @override
  Future<RangerProfile> login({
    required String badgeId,
    required String pin,
  }) async {
    if (loginFails) throw const UnauthorizedException();
    return _ranger;
  }
}

ProviderContainer _container(_FakeAuthRepository repository) {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('AuthController.bootstrap', () {
    test('tanpa sesi tersimpan menjadi unauthenticated', () async {
      final container = _container(_FakeAuthRepository());

      await container.read(authControllerProvider.notifier).bootstrap();

      final state = container.read(authControllerProvider);
      expect(state.status, AuthStatus.unauthenticated);
      expect(state.ranger, isNull);
    });

    test('token valid menjadi authenticated dengan profil ranger', () async {
      final container = _container(_FakeAuthRepository(restored: _ranger));

      await container.read(authControllerProvider.notifier).bootstrap();

      final state = container.read(authControllerProvider);
      expect(state.status, AuthStatus.authenticated);
      expect(state.ranger?.fullName, 'Budi Santoso');
    });
  });

  group('AuthController.login', () {
    test('sukses menjadi authenticated', () async {
      final container = _container(_FakeAuthRepository());

      await container
          .read(authControllerProvider.notifier)
          .login(badgeId: 'RNG-042-KALBAR', pin: '123456');

      final state = container.read(authControllerProvider);
      expect(state.status, AuthStatus.authenticated);
      expect(state.ranger?.squadNumber, 'REGU-ALPHA-02');
    });

    test('gagal melempar ApiException dan kembali unauthenticated', () async {
      final container = _container(_FakeAuthRepository(loginFails: true));
      final controller = container.read(authControllerProvider.notifier);

      await expectLater(
        controller.login(badgeId: 'SALAH', pin: '0000'),
        throwsA(isA<ApiException>()),
      );

      expect(
        container.read(authControllerProvider).status,
        AuthStatus.unauthenticated,
      );
    });
  });
}
