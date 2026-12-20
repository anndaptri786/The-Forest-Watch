import 'package:hive_ce/hive.dart';

import '../../../core/storage/hive_boxes.dart';
import '../domain/stored_report.dart';

/// Kontrak penyimpanan laporan lokal (memudahkan fake di unit test).
abstract interface class OutboxStore {
  Future<List<StoredReport>> all();
  StoredReport? get(String clientId);
  Future<void> put(StoredReport report);
  Future<void> delete(String clientId);
  Stream<void> watch();
  Future<void> clear();
}

/// Outbox laporan berbasis Hive (F-07).
///
/// Semua laporan (draf, menunggu, terkirim) tersimpan di box `outbox`
/// dengan key `client_id`, sehingga tahan restart aplikasi.
class ReportOutbox implements OutboxStore {
  ReportOutbox(this._box);

  final Box<dynamic> _box;

  static Future<ReportOutbox> open() async =>
      ReportOutbox(await Hive.openBox<dynamic>(HiveBoxes.outbox));

  @override
  Future<List<StoredReport>> all() async {
    final reports = _box.values
        .whereType<Map>()
        .map((raw) => StoredReport.fromJson(Map<String, dynamic>.from(raw)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reports;
  }

  @override
  StoredReport? get(String clientId) {
    final raw = _box.get(clientId);
    if (raw is! Map) return null;
    return StoredReport.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> put(StoredReport report) =>
      _box.put(report.clientId, report.toJson());

  @override
  Future<void> delete(String clientId) => _box.delete(clientId);

  @override
  Stream<void> watch() => _box.watch();

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}
