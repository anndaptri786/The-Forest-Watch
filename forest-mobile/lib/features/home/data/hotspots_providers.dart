import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/network/server_status.dart';
import '../../../core/storage/local_cache_service.dart';
import '../domain/dashboard_summary.dart';
import '../domain/hotspot.dart';
import 'hotspots_api.dart';
import 'hotspots_repository.dart';

final hotspotsApiProvider = Provider<HotspotsApi>(
  (ref) => HotspotsApi(ref.watch(dioProvider)),
);

final hotspotsRepositoryProvider = Provider<HotspotsRepository>(
  (ref) => HotspotsRepository(
    api: ref.watch(hotspotsApiProvider),
    cache: ref.watch(localCacheProvider),
  ),
);

/// Filter risiko aktif di beranda (null = semua).
class HotspotFilter extends Notifier<RiskLevel?> {
  @override
  RiskLevel? build() => null;

  void set(RiskLevel? value) => state = value;
}

final hotspotFilterProvider =
    NotifierProvider<HotspotFilter, RiskLevel?>(HotspotFilter.new);

/// Daftar hotspot terbaru — ikut berubah saat filter diganti.
final hotspotsProvider = FutureProvider<List<Hotspot>>((ref) {
  final risk = ref.watch(hotspotFilterProvider);
  final offline = ref.watch(serverStatusProvider).isOffline;
  return ref
      .watch(hotspotsRepositoryProvider)
      .fetchHotspots(risk: risk, forceCache: offline);
});

final hotspotDetailProvider = FutureProvider.family<Hotspot, String>(
  (ref, hotspotId) {
    final offline = ref.watch(serverStatusProvider).isOffline;
    return ref
        .watch(hotspotsRepositoryProvider)
        .fetchDetail(hotspotId, forceCache: offline);
  },
);

final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) {
  final offline = ref.watch(serverStatusProvider).isOffline;
  return ref
      .watch(hotspotsRepositoryProvider)
      .fetchSummary(forceCache: offline);
});
