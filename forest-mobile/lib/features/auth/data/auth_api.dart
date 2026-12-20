import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../../accounts/domain/account.dart';
import '../domain/auth_session.dart';
import '../domain/ranger_profile.dart';

/// Pemanggilan endpoint autentikasi mock backend.
class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  /// `POST /api/v1/auth/login` — badge_id + pin → token + profil ranger.
  Future<AuthSession> login({required String badgeId, required String pin}) {
    return mapApiErrors(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/auth/login',
        data: {'badge_id': badgeId, 'pin': pin},
      );
      return AuthSession.fromJson(response.data!);
    });
  }

  /// `POST /api/v1/auth/register` — pendaftaran mandiri (status pending).
  Future<AccountRecord> register({
    required String badgeId,
    required String fullName,
    required String role,
    required String pin,
    String? squadNumber,
    String? baseCamp,
  }) {
    return mapApiErrors(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/auth/register',
        data: {
          'badge_id': badgeId,
          'full_name': fullName,
          'role': role,
          'pin': pin,
          if (squadNumber != null && squadNumber.trim().isNotEmpty)
            'squad_number': squadNumber.trim(),
          if (baseCamp != null && baseCamp.trim().isNotEmpty)
            'base_camp': baseCamp.trim(),
        },
      );
      return AccountRecord.fromJson(response.data!);
    });
  }

  /// `GET /api/v1/auth/me` — validasi token tersimpan.
  Future<RangerProfile> me() {
    return mapApiErrors(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/auth/me',
      );
      return RangerProfile.fromJson(response.data!);
    });
  }
}
