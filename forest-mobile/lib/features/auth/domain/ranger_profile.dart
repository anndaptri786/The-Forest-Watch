import 'package:json_annotation/json_annotation.dart';

part 'ranger_profile.g.dart';

/// Profil ranger sesuai kontrak `GET /api/v1/auth/me` (PRD Section 5).
///
/// Kunci JSON memakai snake_case (lihat `build.yaml` — field_rename: snake).
@JsonSerializable()
class RangerProfile {
  const RangerProfile({
    required this.rangerId,
    required this.badgeId,
    required this.fullName,
    required this.squadNumber,
    required this.baseCamp,
    required this.role,
  });

  factory RangerProfile.fromJson(Map<String, dynamic> json) =>
      _$RangerProfileFromJson(json);

  final String rangerId;
  final String badgeId;
  final String fullName;
  final String squadNumber;
  final String baseCamp;
  final String role;

  Map<String, dynamic> toJson() => _$RangerProfileToJson(this);
}

/// Peran & hak akses ringkas untuk UI (sumber kebenaran tetap backend).
extension RangerProfileRole on RangerProfile {
  bool get isAdmin => role == 'admin';
  bool get isOperator => role == 'operator';
  bool get isRanger => role == 'ranger';

  /// Admin dan operator Pusdalops boleh melihat semua tugas & membuat tugas.
  bool get canCoordinateDispatch => isAdmin || isOperator;

  String get roleLabel => switch (role) {
    'admin' => 'Admin • Superuser',
    'operator' => 'Operator Pusdalops',
    'ranger' => 'Ranger Lapangan',
    _ => role,
  };

  String get roleShortLabel => switch (role) {
    'admin' => 'Admin',
    'operator' => 'Operator',
    'ranger' => 'Ranger',
    _ => role,
  };
}
