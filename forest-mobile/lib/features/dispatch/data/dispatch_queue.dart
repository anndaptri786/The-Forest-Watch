import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../../core/storage/hive_boxes.dart';

/// Aksi dispatch yang dibuat saat server posko tidak terjangkau.
class PendingDispatchAction {
  const PendingDispatchAction({
    required this.id,
    required this.dispatchId,
    required this.action,
    required this.createdAt,
    this.notes,
    this.reportId,
  });

  factory PendingDispatchAction.fromJson(Map<String, dynamic> json) {
    return PendingDispatchAction(
      id: json['id'] as String? ?? '',
      dispatchId: json['dispatch_id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      notes: json['notes'] as String?,
      reportId: json['report_id'] as String?,
      createdAt: DateTime.tryParse('${json['created_at'] ?? ''}')?.toLocal() ??
          DateTime.now(),
    );
  }

  final String id;
  final String dispatchId;
  final String action;
  final String? notes;
  final String? reportId;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'dispatch_id': dispatchId,
        'action': action,
        'notes': notes,
        'report_id': reportId,
        'created_at': createdAt.toUtc().toIso8601String(),
      };
}

/// Antrean aksi dispatch di Hive (bertahan setelah aplikasi ditutup).
class DispatchQueue {
  DispatchQueue(this._box);

  final Box<dynamic> _box;

  static Future<DispatchQueue> open() async {
    final box = Hive.isBoxOpen(HiveBoxes.dispatchQueue)
        ? Hive.box<dynamic>(HiveBoxes.dispatchQueue)
        : await Hive.openBox<dynamic>(HiveBoxes.dispatchQueue);
    return DispatchQueue(box);
  }

  Future<List<PendingDispatchAction>> pending() async {
    final items = _box.values
        .whereType<Map>()
        .map((item) =>
            PendingDispatchAction.fromJson(Map<String, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  Future<void> add(PendingDispatchAction action) =>
      _box.put(action.id, action.toJson());

  Future<void> remove(String id) => _box.delete(id);

  Future<void> clear() => _box.clear();
}

final dispatchQueueProvider = FutureProvider<DispatchQueue>(
  (ref) => DispatchQueue.open(),
);
