import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../domain/account.dart';

/// Klien endpoint pengelolaan akun (khusus admin Pusdalops).
class AccountsApi {
  AccountsApi(this._dio);

  final Dio _dio;

  String _path(String accountId) =>
      '${AppConfig.apiPrefix}/accounts/${Uri.encodeComponent(accountId)}';

  Future<List<AccountRecord>> list({String? status}) {
    return mapApiErrors(() async {
      final response = await _dio.get<List<dynamic>>(
        '${AppConfig.apiPrefix}/accounts',
        queryParameters: status == null ? null : {'status': status},
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map(
            (item) => AccountRecord.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    });
  }

  Future<AccountRecord> create({
    required String badgeId,
    required String fullName,
    required String role,
    required String pin,
    String? squadNumber,
    String? baseCamp,
  }) {
    return mapApiErrors(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '${AppConfig.apiPrefix}/accounts',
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

  Future<AccountRecord> approve(String accountId) async {
    return _postAccount('${_path(accountId)}/approve');
  }

  Future<AccountRecord> reject(String accountId) async {
    return _postAccount('${_path(accountId)}/reject');
  }

  Future<AccountRecord> deactivate(String accountId) async {
    return _postAccount('${_path(accountId)}/deactivate');
  }

  Future<void> resetPin(String accountId, String pin) {
    return mapApiErrors(() async {
      await _dio.post<Map<String, dynamic>>(
        '${_path(accountId)}/reset-pin',
        data: {'pin': pin},
      );
    });
  }

  Future<AccountRecord> changeRole(String accountId, String role) {
    return mapApiErrors(() async {
      final response = await _dio.patch<Map<String, dynamic>>(
        _path(accountId),
        data: {'role': role},
      );
      return AccountRecord.fromJson(response.data!);
    });
  }

  Future<AccountRecord> _postAccount(String path) {
    return mapApiErrors(() async {
      final response = await _dio.post<Map<String, dynamic>>(path);
      return AccountRecord.fromJson(response.data!);
    });
  }
}
