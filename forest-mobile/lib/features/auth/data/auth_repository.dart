import '../../../core/network/api_exception.dart';
import '../../../core/storage/cache_keys.dart';
import '../../../core/storage/hive_boxes.dart';
import '../../../core/storage/local_cache_service.dart';
import '../../../core/storage/token_storage.dart';
import '../../accounts/domain/account.dart';
import '../domain/ranger_profile.dart';
import 'auth_api.dart';

/// Menyatukan pemanggilan API auth dengan token + profil cache.
class AuthRepository {
  AuthRepository({required this.api, required this.tokenStorage, this.cache});

  final AuthApi api;
  final TokenStorage tokenStorage;
  final LocalCacheService? cache;

  /// Login ke backend lalu simpan token dan profil.
  Future<RangerProfile> login({
    required String badgeId,
    required String pin,
  }) async {
    final session = await api.login(badgeId: badgeId, pin: pin);
    await tokenStorage.saveToken(session.accessToken);
    await _cacheProfile(session.ranger);
    return session.ranger;
  }

  /// Daftarkan akun baru (operator/ranger) — selalu menunggu persetujuan admin.
  Future<AccountRecord> register({
    required String badgeId,
    required String fullName,
    required String role,
    required String pin,
    String? squadNumber,
    String? baseCamp,
  }) {
    return api.register(
      badgeId: badgeId,
      fullName: fullName,
      role: role,
      pin: pin,
      squadNumber: squadNumber,
      baseCamp: baseCamp,
    );
  }

  /// Pulihkan sesi dari token tersimpan.
  ///
  /// Profil cache dipakai lebih dulu agar aplikasi tetap bisa dibuka tanpa
  /// menunggu timeout jaringan. Validasi token dilakukan saat server kembali
  /// online (lihat `AuthController.refreshProfile`).
  Future<RangerProfile?> restoreSession() async {
    final token = await tokenStorage.readToken();
    if (token == null || token.isEmpty) return null;
    final cached = await cachedProfile();
    if (cached != null) return cached;
    try {
      final profile = await api.me();
      await _cacheProfile(profile);
      return profile;
    } on UnauthorizedException {
      await tokenStorage.clear();
      return null;
    } on ApiException {
      return null;
    }
  }

  /// Profil ranger terakhir (untuk mode lapangan dan tampilan awal).
  Future<RangerProfile?> cachedProfile() async {
    try {
      final entry = await cache?.read(
        HiveBoxes.rangerProfile,
        CacheKeys.rangerProfile,
      );
      final json = entry?.data;
      if (json is! Map) return null;
      return RangerProfile.fromJson(Map<String, dynamic>.from(json));
    } catch (_) {
      // Cache belum tersedia (mis. Hive belum diinisialisasi pada test).
      return null;
    }
  }

  /// Validasi ulang token ke server dan segarkan profil cache.
  Future<RangerProfile> refreshProfile() async {
    final profile = await api.me();
    await _cacheProfile(profile);
    return profile;
  }

  Future<void> clearSession() async {
    await tokenStorage.clear();
    await cache?.delete(HiveBoxes.rangerProfile, CacheKeys.rangerProfile);
  }

  Future<void> _cacheProfile(RangerProfile profile) async {
    await cache?.write(
      HiveBoxes.rangerProfile,
      CacheKeys.rangerProfile,
      profile.toJson(),
    );
  }
}
