import 'package:json_annotation/json_annotation.dart';

import 'ranger_profile.dart';

part 'auth_session.g.dart';

/// Respons `POST /api/v1/auth/login` (PRD Section 5).
@JsonSerializable()
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    required this.ranger,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) =>
      _$AuthSessionFromJson(json);

  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final RangerProfile ranger;

  Map<String, dynamic> toJson() => _$AuthSessionToJson(this);
}
