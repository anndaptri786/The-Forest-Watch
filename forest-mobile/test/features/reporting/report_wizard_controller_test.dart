import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forest_watch/core/location/location_providers.dart';
import 'package:forest_watch/core/location/location_service.dart';
import 'package:forest_watch/core/network/api_exception.dart';
import 'package:forest_watch/core/sync/sync_engine.dart';
import 'package:forest_watch/core/sync/sync_providers.dart';
import 'package:forest_watch/core/sync/sync_status.dart';
import 'package:forest_watch/features/reporting/data/reports_repository.dart';
import 'package:forest_watch/features/reporting/domain/report_draft.dart';
import 'package:forest_watch/features/reporting/domain/report_result.dart';
import 'package:forest_watch/features/reporting/presentation/report_wizard_controller.dart';

import '../../support/in_memory_outbox.dart';

class _FakeLocationService extends LocationService {
  _FakeLocationService({this.error});

  final String? error;

  @override
  Future<GeoPoint> currentPosition() async {
    if (error != null) throw LocationException(error!);
    return GeoPoint(
      latitude: -2.53421,
      longitude: 111.45231,
      accuracyM: 5,
      capturedAt: DateTime.utc(2026, 10, 20, 12),
    );
  }
}

class _FakeReportsRepository implements ReportsRepository {
  _FakeReportsRepository({this.error});

  final ApiException? error;
  ReportDraft? lastDraft;
  List<String>? lastPhotoPaths;
  int calls = 0;

  @override
  Future<ReportResult> submit(
    ReportDraft draft, {
    List<String> photoPaths = const [],
  }) async {
    calls += 1;
    lastDraft = draft;
    lastPhotoPaths = photoPaths;
    if (error != null) throw error!;
    return ReportResult(
      reportId: 'REP-20261020-0099',
      status: 'VERIFIED_ACTIVE_FIRE',
      syncedAt: DateTime.utc(2026, 10, 20, 12),
      dashboardBroadcast: true,
    );
  }
}

ProviderContainer _container({
  LocationService? location,
  ReportsRepository? repository,
  InMemoryOutbox? outbox,
}) {
  final store = outbox ?? InMemoryOutbox();
  final container = ProviderContainer(
    overrides: [
      locationServiceProvider.overrideWithValue(
        location ?? _FakeLocationService(),
      ),
      syncEngineProvider.overrideWith(
        (ref) async => SyncEngine(
          repository: repository ?? _FakeReportsRepository(),
          outbox: store,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('init memuat lokasi + menyimpan hotspot & client_id', () async {
    final container = _container();
    final notifier = container.read(reportWizardProvider.notifier);

    await notifier.init(hotspotId: 'HS-20261020-0090');
    final state = container.read(reportWizardProvider);

    expect(state.step, 0);
    expect(state.location, isNotNull);
    expect(state.location!.accuracyM, 5);
    expect(state.hotspotId, 'HS-20261020-0090');
    expect(state.clientId, isNotEmpty);
    expect(state.fixingLocation, isFalse);
    expect(notifier.validateLocationStep(), isNull);
  });

  test('lokasi gagal → pesan error dan langkah terkunci', () async {
    final container = _container(
      location: _FakeLocationService(error: 'Izin lokasi ditolak.'),
    );
    final notifier = container.read(reportWizardProvider.notifier);

    await notifier.init();
    final state = container.read(reportWizardProvider);

    expect(state.location, isNull);
    expect(state.locationError, 'Izin lokasi ditolak.');
    expect(notifier.validateLocationStep(), 'Izin lokasi ditolak.');
  });

  test('submit sukses → result terisi, outbox SYNCED, draft + foto benar',
      () async {
    final repository = _FakeReportsRepository();
    final outbox = InMemoryOutbox();
    final container = _container(repository: repository, outbox: outbox);
    final notifier = container.read(reportWizardProvider.notifier);

    await notifier.init(hotspotId: 'HS-20261020-0090');
    notifier.addPhoto('/tmp/foto_a.jpg');
    notifier.addPhoto('/tmp/foto_b.jpg');
    notifier.commitDetails(
      description: 'Asap tebal terlihat dari posko.',
      urgencyStatus: UrgencyStatus.daruratEvakuasi,
      estimatedAreaM2: 200,
      vegetationType: 'Semak',
      windDirection: 'timur laut',
      waterAccess: WaterAccess.near,
    );
    notifier.goToStep(2);
    await notifier.submit();

    final state = container.read(reportWizardProvider);
    expect(state.result, isNotNull);
    expect(state.result!.reportId, 'REP-20261020-0099');
    expect(state.submitting, isFalse);
    expect(state.submitError, isNull);

    expect(repository.lastDraft, isNotNull);
    expect(repository.lastDraft!.hotspotId, 'HS-20261020-0090');
    expect(repository.lastDraft!.urgencyStatus, UrgencyStatus.daruratEvakuasi);
    expect(repository.lastDraft!.clientId, state.clientId);
    expect(repository.lastDraft!.latitude, closeTo(-2.53421, 1e-6));
    expect(repository.lastPhotoPaths, ['/tmp/foto_a.jpg', '/tmp/foto_b.jpg']);

    final stored = outbox.get(state.clientId);
    expect(stored, isNotNull);
    expect(stored!.status, SyncStatus.synced);
    expect(stored.serverReportId, 'REP-20261020-0099');
    expect(stored.photoPaths, ['/tmp/foto_a.jpg', '/tmp/foto_b.jpg']);
  });

  test('submit offline → tersimpan PENDING di outbox, queued=true', () async {
    final repository = _FakeReportsRepository(error: const NetworkException());
    final outbox = InMemoryOutbox();
    final container = _container(repository: repository, outbox: outbox);
    final notifier = container.read(reportWizardProvider.notifier);

    await notifier.init();
    notifier.addPhoto('/tmp/foto_a.jpg');
    notifier.commitDetails(
      description: 'Asap terlihat, sinyal hilang.',
      urgencyStatus: UrgencyStatus.butuhBantuan,
    );
    final clientId = container.read(reportWizardProvider).clientId;

    await notifier.submit();
    var state = container.read(reportWizardProvider);

    expect(state.queued, isTrue);
    expect(state.result, isNull);
    expect(state.submitError, isNull);
    final stored = outbox.get(clientId);
    expect(stored, isNotNull);
    expect(stored!.status, SyncStatus.pending);
    expect(stored.attempts, 1);
    expect(stored.lastError, contains('Tidak dapat terhubung'));
    expect(repository.calls, 1);

    // Menekan submit lagi saat queued tidak mengirim duplikat.
    await notifier.submit();
    state = container.read(reportWizardProvider);
    expect(repository.calls, 1);
    expect(state.queued, isTrue);
  });

  test('submit tanpa foto → ditolak client-side, repo tidak dipanggil',
      () async {
    final repository = _FakeReportsRepository();
    final container = _container(repository: repository);
    final notifier = container.read(reportWizardProvider.notifier);

    await notifier.init();
    notifier.commitDetails(
      description: 'Api kecil dapat dipadamkan sendiri.',
      urgencyStatus: UrgencyStatus.terkendali,
    );

    await notifier.submit();
    final state = container.read(reportWizardProvider);

    expect(state.result, isNull);
    expect(state.submitError, contains('Lampirkan minimal 1 foto bukti'));
    expect(repository.lastDraft, isNull);
  });

  test('addPhoto dibatasi 5 dan removePhoto menghapus entri', () async {
    final container = _container();
    final notifier = container.read(reportWizardProvider.notifier);
    await notifier.init();

    for (var i = 0; i < 7; i++) {
      notifier.addPhoto('/tmp/foto_$i.jpg');
    }
    var state = container.read(reportWizardProvider);
    expect(state.photoPaths.length, ReportWizardController.maxPhotos);
    expect(state.photoPaths.last, '/tmp/foto_4.jpg');

    notifier.removePhoto(0);
    state = container.read(reportWizardProvider);
    expect(state.photoPaths.length, 4);
    expect(state.photoPaths.first, '/tmp/foto_1.jpg');
  });

  test('submit gagal (foto wajib 422) → FAILED + pesan server, client_id tetap',
      () async {
    final repository = _FakeReportsRepository(
      error: const ValidationException(
        'Minimal 1 foto bukti wajib dilampirkan.',
      ),
    );
    final container = _container(repository: repository);
    final notifier = container.read(reportWizardProvider.notifier);

    await notifier.init();
    notifier.addPhoto('/tmp/foto_a.jpg');
    notifier.setUrgency(UrgencyStatus.terkendali);
    notifier.commitDetails(
      description: 'Api kecil dapat dipadamkan sendiri.',
      urgencyStatus: UrgencyStatus.terkendali,
    );
    final clientId = container.read(reportWizardProvider).clientId;

    await notifier.submit();
    final state = container.read(reportWizardProvider);

    expect(state.result, isNull);
    expect(state.submitting, isFalse);
    expect(state.submitError, contains('Minimal 1 foto bukti wajib'));
    expect(repository.lastDraft!.clientId, clientId);
  });
}
