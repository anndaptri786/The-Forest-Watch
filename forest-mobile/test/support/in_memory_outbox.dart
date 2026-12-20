import 'dart:async';

import 'package:forest_watch/features/reports/data/report_outbox.dart';
import 'package:forest_watch/features/reports/domain/stored_report.dart';

/// Outbox in-memory untuk unit test (tanpa Hive/Flutter plugin).
class InMemoryOutbox implements OutboxStore {
  final Map<String, StoredReport> _reports = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Future<List<StoredReport>> all() async {
    final reports = _reports.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reports;
  }

  @override
  StoredReport? get(String clientId) => _reports[clientId];

  @override
  Future<void> put(StoredReport report) async {
    _reports[report.clientId] = report;
    _changes.add(null);
  }

  @override
  Future<void> delete(String clientId) async {
    _reports.remove(clientId);
    _changes.add(null);
  }

  @override
  Stream<void> watch() => _changes.stream;

  @override
  Future<void> clear() async {
    _reports.clear();
    _changes.add(null);
  }
}
