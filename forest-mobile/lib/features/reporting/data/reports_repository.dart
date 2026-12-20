import '../domain/report_draft.dart';
import '../domain/report_result.dart';
import 'reports_api.dart';

/// Kontrak pengiriman laporan (memudahkan fake di test & outbox M7).
abstract interface class ReportsRepository {
  Future<ReportResult> submit(
    ReportDraft draft, {
    List<String> photoPaths,
  });
}

/// Implementasi berbasis REST mock backend.
class ApiReportsRepository implements ReportsRepository {
  ApiReportsRepository(this.api);

  final ReportsApi api;

  @override
  Future<ReportResult> submit(
    ReportDraft draft, {
    List<String> photoPaths = const [],
  }) =>
      api.create(draft, photoPaths: photoPaths);
}
