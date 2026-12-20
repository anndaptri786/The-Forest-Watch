import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/storage/local_cache_service.dart';
import '../../../core/storage/storage_providers.dart';
import '../domain/ranger_profile.dart';
import 'auth_api.dart';
import 'auth_repository.dart';

/// Klien endpoint auth (Dio bersama + token interceptor).
final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(dioProvider));
});

/// Repositori auth: API + penyimpanan token.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    api: ref.watch(authApiProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    cache: ref.watch(localCacheProvider),
  );
});

/// Profil terakhir untuk tombol "Masuk Mode Lapangan" di halaman login.
final cachedProfileProvider = FutureProvider<RangerProfile?>(
  (ref) => ref.watch(authRepositoryProvider).cachedProfile(),
);
