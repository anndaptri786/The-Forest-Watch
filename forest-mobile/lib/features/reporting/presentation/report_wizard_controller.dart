import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/location/location_providers.dart';
import '../../../core/location/location_service.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/sync/sync_status.dart';
import '../domain/report_draft.dart';
import '../domain/report_result.dart';

/// Status wizard laporan ground-check (3 langkah: lokasi → detail → konfirmasi).
@immutable
class ReportWizardState {
  const ReportWizardState({
    this.step = 0,
    this.clientId = '',
    this.hotspotId,
    this.fixingLocation = false,
    this.location,
    this.locationError,
    this.urgencyStatus,
    this.description = '',
    this.estimatedAreaM2,
    this.vegetationType = '',
    this.windDirection = '',
    this.waterAccess,
    this.submitting = false,
    this.submitError,
    this.result,
    this.queued = false,
    this.photoPaths = const [],
  });

  final int step;
  final String clientId;
  final String? hotspotId;
  final bool fixingLocation;
  final GeoPoint? location;
  final String? locationError;
  final UrgencyStatus? urgencyStatus;
  final String description;
  final double? estimatedAreaM2;
  final String vegetationType;
  final String windDirection;
  final WaterAccess? waterAccess;
  final bool submitting;
  final String? submitError;
  final ReportResult? result;

  /// True jika laporan tersimpan di outbox tetapi belum terkirim (offline).
  final bool queued;
  final List<String> photoPaths;

  ReportWizardState copyWith({
    int? step,
    String? clientId,
    String? hotspotId,
    bool clearHotspot = false,
    bool? fixingLocation,
    GeoPoint? location,
    String? locationError,
    bool clearLocationError = false,
    UrgencyStatus? urgencyStatus,
    String? description,
    double? estimatedAreaM2,
    bool clearEstimatedArea = false,
    String? vegetationType,
    String? windDirection,
    WaterAccess? waterAccess,
    bool? submitting,
    String? submitError,
    bool clearSubmitError = false,
    ReportResult? result,
    bool? queued,
    List<String>? photoPaths,
  }) {
    return ReportWizardState(
      step: step ?? this.step,
      clientId: clientId ?? this.clientId,
      hotspotId: clearHotspot ? null : (hotspotId ?? this.hotspotId),
      fixingLocation: fixingLocation ?? this.fixingLocation,
      location: location ?? this.location,
      locationError:
          clearLocationError ? null : (locationError ?? this.locationError),
      urgencyStatus: urgencyStatus ?? this.urgencyStatus,
      description: description ?? this.description,
      estimatedAreaM2:
          clearEstimatedArea ? null : (estimatedAreaM2 ?? this.estimatedAreaM2),
      vegetationType: vegetationType ?? this.vegetationType,
      windDirection: windDirection ?? this.windDirection,
      waterAccess: waterAccess ?? this.waterAccess,
      submitting: submitting ?? this.submitting,
      submitError:
          clearSubmitError ? null : (submitError ?? this.submitError),
      result: result ?? this.result,
      queued: queued ?? this.queued,
      photoPaths: photoPaths ?? this.photoPaths,
    );
  }
}

class ReportWizardController extends Notifier<ReportWizardState> {
  @override
  ReportWizardState build() => const ReportWizardState();

  /// Mulai sesi wizard baru (client_id stabil selama sesi — kunci idempotensi).
  Future<void> init({String? hotspotId}) async {
    state = ReportWizardState(
      clientId: const Uuid().v4(),
      hotspotId: hotspotId,
      fixingLocation: true,
    );
    await _loadLocation();
  }

  Future<void> refreshLocation() async {
    state = state.copyWith(fixingLocation: true, clearLocationError: true);
    await _loadLocation();
  }

  Future<void> _loadLocation() async {
    try {
      final point = await ref.read(locationServiceProvider).currentPosition();
      state = state.copyWith(
        location: point,
        fixingLocation: false,
        clearLocationError: true,
      );
    } on LocationException catch (error) {
      state = state.copyWith(
        fixingLocation: false,
        locationError: error.message,
      );
    } catch (_) {
      state = state.copyWith(
        fixingLocation: false,
        locationError: 'Gagal mengambil lokasi GPS. Coba lagi.',
      );
    }
  }

  void clearHotspot() => state = state.copyWith(clearHotspot: true);

  void setUrgency(UrgencyStatus value) =>
      state = state.copyWith(urgencyStatus: value);

  void setWaterAccess(WaterAccess value) =>
      state = state.copyWith(waterAccess: value);

  /// Batas foto bukti per laporan (kontrak backend).
  static const int maxPhotos = 5;

  void addPhoto(String path) {
    if (state.photoPaths.length >= maxPhotos) return;
    state = state.copyWith(photoPaths: [...state.photoPaths, path]);
  }

  void removePhoto(int index) {
    if (index < 0 || index >= state.photoPaths.length) return;
    final photos = [...state.photoPaths]..removeAt(index);
    state = state.copyWith(photoPaths: photos);
  }

  void commitDetails({
    required String description,
    required UrgencyStatus urgencyStatus,
    double? estimatedAreaM2,
    String vegetationType = '',
    String windDirection = '',
    WaterAccess? waterAccess,
  }) {
    state = state.copyWith(
      description: description,
      urgencyStatus: urgencyStatus,
      estimatedAreaM2: estimatedAreaM2,
      clearEstimatedArea: estimatedAreaM2 == null,
      vegetationType: vegetationType,
      windDirection: windDirection,
      waterAccess: waterAccess,
    );
  }

  /// Validasi langkah 1; null jika boleh lanjut.
  String? validateLocationStep() {
    if (state.location == null) {
      return state.locationError ??
          'Lokasi GPS belum tersedia. Tunggu atau coba lagi.';
    }
    return null;
  }

  void goToStep(int step) => state = state.copyWith(step: step.clamp(0, 2));

  /// Simpan laporan ke outbox lalu coba kirim segera (F-07).
  ///
  /// Laporan selalu tersimpan lebih dulu sehingga submit tetap berhasil saat
  /// offline; sinkronisasi otomatis menangani pengiriman ulang. `client_id`
  /// dipertahankan agar retry tidak menghasilkan duplikat di server.
  Future<void> submit() async {
    if (state.submitting || state.result != null || state.queued) return;

    final location = state.location;
    final urgency = state.urgencyStatus;
    if (location == null) {
      state = state.copyWith(submitError: 'Lokasi GPS belum tersedia.');
      return;
    }
    if (urgency == null) {
      state = state.copyWith(submitError: 'Status urgensi belum dipilih.');
      return;
    }
    if (state.photoPaths.isEmpty) {
      state = state.copyWith(
        submitError: 'Lampirkan minimal 1 foto bukti sebelum mengirim laporan.',
      );
      return;
    }

    state = state.copyWith(submitting: true, clearSubmitError: true);
    try {
      final draft = ReportDraft(
        clientId: state.clientId,
        latitude: location.latitude,
        longitude: location.longitude,
        gpsAccuracyM: location.accuracyM,
        hotspotId: state.hotspotId,
        urgencyStatus: urgency,
        description: state.description,
        estimatedAreaM2: state.estimatedAreaM2,
        vegetationType:
            state.vegetationType.isEmpty ? null : state.vegetationType,
        windDirection:
            state.windDirection.isEmpty ? null : state.windDirection,
        waterAccess: state.waterAccess,
      );

      final engine = await ref.read(syncEngineProvider.future);
      final stored = await engine.submitNow(
        draft,
        photoPaths: state.photoPaths,
      );

      if (stored.isSynced && stored.serverReportId != null) {
        state = state.copyWith(
          submitting: false,
          result: ReportResult(
            reportId: stored.serverReportId!,
            status: stored.serverStatus ?? 'SUBMITTED',
            syncedAt: stored.serverSyncedAt ?? DateTime.now(),
            dashboardBroadcast: stored.serverDashboardBroadcast,
          ),
        );
      } else if (stored.status == SyncStatus.failed) {
        state = state.copyWith(
          submitting: false,
          submitError: stored.lastError ??
              'Laporan gagal dikirim. Periksa data lalu coba lagi.',
        );
      } else {
        // Offline / gangguan sementara: laporan aman di outbox.
        state = state.copyWith(submitting: false, queued: true);
      }
    } catch (_) {
      state = state.copyWith(
        submitting: false,
        submitError: 'Gagal menyimpan laporan. Coba lagi.',
      );
    }
  }
}

final reportWizardProvider =
    NotifierProvider<ReportWizardController, ReportWizardState>(
  ReportWizardController.new,
);
