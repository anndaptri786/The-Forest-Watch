import '../../home/domain/hotspot.dart';

/// Status siklus hidup tugas dispatch (Fase 2).
enum DispatchStatus { pending, accepted, enRoute, completed, declined, cancelled }

extension DispatchStatusInfo on DispatchStatus {
  String get wireName => switch (this) {
        DispatchStatus.pending => 'PENDING',
        DispatchStatus.accepted => 'ACCEPTED',
        DispatchStatus.enRoute => 'EN_ROUTE',
        DispatchStatus.completed => 'COMPLETED',
        DispatchStatus.declined => 'DECLINED',
        DispatchStatus.cancelled => 'CANCELLED',
      };

  String get label => switch (this) {
        DispatchStatus.pending => 'Menunggu diterima',
        DispatchStatus.accepted => 'Diterima',
        DispatchStatus.enRoute => 'Menuju lokasi',
        DispatchStatus.completed => 'Selesai',
        DispatchStatus.declined => 'Ditolak',
        DispatchStatus.cancelled => 'Dibatalkan',
      };

  bool get isActive =>
      this == DispatchStatus.pending ||
      this == DispatchStatus.accepted ||
      this == DispatchStatus.enRoute;

  static DispatchStatus fromWire(String? value) => switch (value) {
        'ACCEPTED' => DispatchStatus.accepted,
        'EN_ROUTE' => DispatchStatus.enRoute,
        'COMPLETED' => DispatchStatus.completed,
        'DECLINED' => DispatchStatus.declined,
        'CANCELLED' => DispatchStatus.cancelled,
        _ => DispatchStatus.pending,
      };
}

/// Tugas ground-check yang ditugaskan Pusdalops (otomatis atau manual).
class DispatchTask {
  const DispatchTask({
    required this.dispatchId,
    required this.hotspotId,
    required this.hotspotLatitude,
    required this.hotspotLongitude,
    required this.priority,
    required this.rangerId,
    required this.rangerName,
    required this.squadNumber,
    required this.status,
    required this.assignedAt,
    required this.createdAt,
    this.conservationArea,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.closedAt,
    this.deadlineAt,
    this.distanceFromBaseKm,
    this.reportId,
    this.notes,
    this.source = 'MANUAL',
  });

  factory DispatchTask.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? value) =>
        value is String ? DateTime.tryParse(value)?.toLocal() : null;
    final priority = (json['priority'] as String? ?? 'LOW').toUpperCase();
    return DispatchTask(
      dispatchId: json['dispatch_id'] as String? ?? '',
      hotspotId: json['hotspot_id'] as String? ?? '',
      hotspotLatitude:
          (json['hotspot_latitude'] as num?)?.toDouble() ?? 0,
      hotspotLongitude:
          (json['hotspot_longitude'] as num?)?.toDouble() ?? 0,
      conservationArea: json['conservation_area'] as String?,
      priority: RiskLevel.values.firstWhere(
        (value) => value.name.toUpperCase() == priority,
        orElse: () => RiskLevel.low,
      ),
      rangerId: json['ranger_id'] as String? ?? '',
      rangerName: json['ranger_name'] as String? ?? '',
      squadNumber: json['squad_number'] as String? ?? '',
      status: DispatchStatusInfo.fromWire(json['status'] as String?),
      assignedAt: parse(json['assigned_at']) ?? DateTime.now(),
      acceptedAt: parse(json['accepted_at']),
      startedAt: parse(json['started_at']),
      completedAt: parse(json['completed_at']),
      closedAt: parse(json['closed_at']),
      deadlineAt: parse(json['deadline_at']),
      distanceFromBaseKm:
          (json['distance_from_base_km'] as num?)?.toDouble(),
      reportId: json['report_id'] as String?,
      notes: json['notes'] as String?,
      source: json['source'] as String? ?? 'MANUAL',
      createdAt: parse(json['created_at']) ?? DateTime.now(),
    );
  }


  Map<String, dynamic> toJson() => <String, dynamic>{
        'dispatch_id': dispatchId,
        'hotspot_id': hotspotId,
        'hotspot_latitude': hotspotLatitude,
        'hotspot_longitude': hotspotLongitude,
        'conservation_area': conservationArea,
        'priority': priority.name.toUpperCase(),
        'ranger_id': rangerId,
        'ranger_name': rangerName,
        'squad_number': squadNumber,
        'status': status.wireName,
        'assigned_at': assignedAt.toUtc().toIso8601String(),
        'accepted_at': acceptedAt?.toUtc().toIso8601String(),
        'started_at': startedAt?.toUtc().toIso8601String(),
        'completed_at': completedAt?.toUtc().toIso8601String(),
        'closed_at': closedAt?.toUtc().toIso8601String(),
        'deadline_at': deadlineAt?.toUtc().toIso8601String(),
        'distance_from_base_km': distanceFromBaseKm,
        'report_id': reportId,
        'notes': notes,
        'source': source,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  DispatchTask copyWith({
    DispatchStatus? status,
    DateTime? acceptedAt,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? closedAt,
    String? reportId,
    String? notes,
  }) {
    return DispatchTask(
      dispatchId: dispatchId,
      hotspotId: hotspotId,
      hotspotLatitude: hotspotLatitude,
      hotspotLongitude: hotspotLongitude,
      conservationArea: conservationArea,
      priority: priority,
      rangerId: rangerId,
      rangerName: rangerName,
      squadNumber: squadNumber,
      status: status ?? this.status,
      assignedAt: assignedAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      closedAt: closedAt ?? this.closedAt,
      deadlineAt: deadlineAt,
      distanceFromBaseKm: distanceFromBaseKm,
      reportId: reportId ?? this.reportId,
      notes: notes ?? this.notes,
      source: source,
      createdAt: createdAt,
    );
  }

  final String dispatchId;
  final String hotspotId;
  final double hotspotLatitude;
  final double hotspotLongitude;
  final String? conservationArea;
  final RiskLevel priority;
  final String rangerId;
  final String rangerName;
  final String squadNumber;
  final DispatchStatus status;
  final DateTime assignedAt;
  final DateTime? acceptedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? closedAt;
  final DateTime? deadlineAt;
  final double? distanceFromBaseKm;
  final String? reportId;
  final String? notes;

  /// `AUTO` untuk dispatch otomatis dari hotspot kritis, `MANUAL` dari admin.
  final String source;
  final DateTime createdAt;

  bool get isActive => status.isActive;

  bool get isOverdue =>
      isActive && deadlineAt != null && DateTime.now().isAfter(deadlineAt!);
}
