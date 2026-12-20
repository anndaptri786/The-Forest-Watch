import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../accounts/domain/account.dart';
import '../data/auth_providers.dart';
import '../domain/ranger_profile.dart';

/// Status sesi ranger.
enum AuthStatus { unknown, unauthenticated, authenticated }

@immutable
class AuthState {
  const AuthState({
    required this.status,
    this.ranger,
    this.isLocalOnly = false,
  });

  final AuthStatus status;

  /// Profil ranger aktif (null bila belum login).
  final RangerProfile? ranger;

  /// True bila masuk lewat "Mode Lapangan" tanpa token server.
  final bool isLocalOnly;

  bool get isAuthenticated => status == AuthStatus.authenticated;
}

/// Pengendali sesi login ranger (fitur F-01).
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState(status: AuthStatus.unknown);

  /// Dipanggil halaman splash: pulihkan sesi dari token tersimpan.
  Future<void> bootstrap() async {
    final ranger = await ref.read(authRepositoryProvider).restoreSession();
    if (!ref.mounted) return;
    state = ranger == null
        ? const AuthState(status: AuthStatus.unauthenticated)
        : AuthState(status: AuthStatus.authenticated, ranger: ranger);
  }

  /// Login nyata ke `POST /api/v1/auth/login`.
  ///
  /// Melempar [ApiException] bila gagal (mis. kredensial salah) — UI yang
  /// menampilkan pesannya.
  Future<void> login({required String badgeId, required String pin}) async {
    try {
      final ranger = await ref
          .read(authRepositoryProvider)
          .login(badgeId: badgeId, pin: pin);
      state = AuthState(status: AuthStatus.authenticated, ranger: ranger);
    } on ApiException {
      state = const AuthState(status: AuthStatus.unauthenticated);
      rethrow;
    }
  }

  /// Daftar akun baru (operator/ranger) → pending sampai disetujui admin.
  Future<AccountRecord> register({
    required String badgeId,
    required String fullName,
    required String role,
    required String pin,
    String? squadNumber,
    String? baseCamp,
  }) {
    return ref
        .read(authRepositoryProvider)
        .register(
          badgeId: badgeId,
          fullName: fullName,
          role: role,
          pin: pin,
          squadNumber: squadNumber,
          baseCamp: baseCamp,
        );
  }

  /// Masuk memakai profil + data seed lokal, tanpa token server.
  Future<bool> enterOfflineMode() async {
    final profile = await ref.read(authRepositoryProvider).cachedProfile();
    if (profile == null) return false;
    state = AuthState(
      status: AuthStatus.authenticated,
      ranger: profile,
      isLocalOnly: true,
    );
    return true;
  }

  /// Validasi ulang sesi saat server kembali online.
  Future<void> refreshProfile() async {
    if (state.status != AuthStatus.authenticated || state.isLocalOnly) return;
    try {
      final profile = await ref.read(authRepositoryProvider).refreshProfile();
      if (!ref.mounted) return;
      state = AuthState(status: AuthStatus.authenticated, ranger: profile);
    } on UnauthorizedException {
      await signOut();
    } on ApiException {
      // Server belum stabil; pertahankan sesi cache.
    }
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).clearSession();
    ref.invalidate(cachedProfileProvider);
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
