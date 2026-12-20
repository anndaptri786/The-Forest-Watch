/// Akun pengguna dari `/api/v1/accounts` (admin) dan `/auth/register`.
class AccountRecord {
  const AccountRecord({
    required this.accountId,
    required this.badgeId,
    required this.fullName,
    required this.squadNumber,
    required this.baseCamp,
    required this.role,
    required this.status,
    this.baseLocation,
    this.createdAt,
    this.createdBy,
    this.approvedAt,
    this.approvedBy,
    this.lastLoginAt,
  });

  factory AccountRecord.fromJson(Map<String, dynamic> json) {
    return AccountRecord(
      accountId: '${json['account_id'] ?? ''}',
      badgeId: '${json['badge_id'] ?? ''}',
      fullName: '${json['full_name'] ?? ''}',
      squadNumber: '${json['squad_number'] ?? ''}',
      baseCamp: '${json['base_camp'] ?? ''}',
      role: '${json['role'] ?? 'ranger'}',
      status: '${json['status'] ?? 'pending'}',
      baseLocation: json['base_location'] is Map
          ? Map<String, dynamic>.from(json['base_location'] as Map)
          : null,
      createdAt: json['created_at'] as String?,
      createdBy: json['created_by'] as String?,
      approvedAt: json['approved_at'] as String?,
      approvedBy: json['approved_by'] as String?,
      lastLoginAt: json['last_login_at'] as String?,
    );
  }

  final String accountId;
  final String badgeId;
  final String fullName;
  final String squadNumber;
  final String baseCamp;
  final String role;
  final String status;
  final Map<String, dynamic>? baseLocation;
  final String? createdAt;
  final String? createdBy;
  final String? approvedAt;
  final String? approvedBy;
  final String? lastLoginAt;

  bool get isPending => status == 'pending';
  bool get isActive => status == 'active';
  bool get isInactive => status == 'inactive';
  bool get isAdmin => role == 'admin';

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

  String get statusLabel => switch (status) {
    'pending' => 'Menunggu',
    'active' => 'Aktif',
    'inactive' => 'Nonaktif',
    _ => status,
  };
}
