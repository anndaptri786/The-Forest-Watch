import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/network/server_status.dart';
import '../../../core/storage/local_cache_service.dart';
import '../../auth/domain/ranger_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/dispatch_task.dart';
import 'dispatch_api.dart';
import 'dispatch_queue.dart';
import 'dispatch_repository.dart';

final dispatchApiProvider = Provider<DispatchApi>(
  (ref) => DispatchApi(ref.watch(dioProvider)),
);

final dispatchRepositoryProvider = Provider<DispatchRepository>(
  (ref) => DispatchRepository(
    api: ref.watch(dispatchApiProvider),
    cache: ref.watch(localCacheProvider),
    queue: () => ref.read(dispatchQueueProvider.future),
  ),
);

/// Daftar tugas: ranger melihat miliknya, admin & operator melihat semua.
final dispatchListProvider = FutureProvider<List<DispatchTask>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth.status != AuthStatus.authenticated) return const [];
  final ranger = auth.ranger;
  final rangerId = ranger != null && ranger.isRanger ? ranger.rangerId : null;
  final offline = ref.watch(serverStatusProvider).isOffline;
  return ref
      .watch(dispatchRepositoryProvider)
      .list(rangerId: rangerId, forceCache: offline);
});

final dispatchDetailProvider = FutureProvider.family<DispatchTask, String>((
  ref,
  dispatchId,
) {
  final offline = ref.watch(serverStatusProvider).isOffline;
  return ref
      .watch(dispatchRepositoryProvider)
      .detail(dispatchId, forceCache: offline);
});

/// Hanya tugas yang masih berjalan (badge & banner beranda).
final activeDispatchesProvider = Provider<AsyncValue<List<DispatchTask>>>((
  ref,
) {
  return ref
      .watch(dispatchListProvider)
      .whenData((tasks) => tasks.where((task) => task.isActive).toList());
});

final activeDispatchCountProvider = Provider<int>((ref) {
  return ref.watch(activeDispatchesProvider).value?.length ?? 0;
});

/// Direktori ranger untuk formulir dispatch manual (admin & operator).
final dispatchRangersProvider = FutureProvider<List<RangerProfile>>((ref) {
  final auth = ref.watch(authControllerProvider);
  if (auth.status != AuthStatus.authenticated ||
      !(auth.ranger?.canCoordinateDispatch ?? false)) {
    return const [];
  }
  final offline = ref.watch(serverStatusProvider).isOffline;
  return ref.watch(dispatchRepositoryProvider).rangers(forceCache: offline);
});
