import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/cache_keys.dart';
import '../../../core/storage/hive_boxes.dart';
import '../../../core/storage/local_cache_service.dart';
import '../domain/dispatch_task.dart';
import 'dispatch_api.dart';
import 'dispatch_providers.dart';
import 'dispatch_queue.dart';

/// Mengirim aksi dispatch yang tertunda saat server posko kembali online.
class DispatchSyncService {
  DispatchSyncService({
    required this.api,
    required this.queue,
    required this.cache,
  });

  final DispatchApi api;
  final DispatchQueue queue;
  final LocalCacheService cache;

  Future<int> flush() async {
    final actions = await queue.pending();
    var handled = 0;
    for (final pending in actions) {
      try {
        final task = await api.action(
          pending.dispatchId,
          pending.action,
          notes: pending.notes,
          reportId: pending.reportId,
          clientActionId: pending.id,
        );
        await _storeTask(task);
        await queue.remove(pending.id);
        handled++;
      } on ConflictException {
        // Server sudah lebih dulu mengubah status; server menang.
        await queue.remove(pending.id);
        try {
          final latest = await api.detail(pending.dispatchId);
          await _storeTask(latest);
        } catch (_) {
          // Provider akan memuat ulang dari server saat invalidasi.
        }
        handled++;
      } on UnauthorizedException {
        break;
      } on ApiException catch (error) {
        if (isOfflineFallbackError(error)) break;
        // Aksi ditolak permanen (mis. 404/422): buang agar antrean tidak macet.
        await queue.remove(pending.id);
        handled++;
      }
    }
    return handled;
  }

  Future<void> _storeTask(DispatchTask task) async {
    await cache.write(
      HiveBoxes.dispatchCache,
      CacheKeys.dispatchDetail(task.dispatchId),
      task.toJson(),
    );
    final keys = await cache.keys(HiveBoxes.dispatchCache);
    for (final key in keys) {
      if (!key.startsWith('list:dispatch:')) continue;
      final entry = await cache.read(HiveBoxes.dispatchCache, key);
      final data = entry?.data;
      if (data is! List) continue;
      final items = data
          .whereType<Map>()
          .map((item) =>
              DispatchTask.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      var changed = false;
      final updated = <DispatchTask>[];
      for (final item in items) {
        if (item.dispatchId == task.dispatchId) {
          updated.add(task);
          changed = true;
        } else {
          updated.add(item);
        }
      }
      if (!changed) continue;
      await cache.write(
        HiveBoxes.dispatchCache,
        key,
        updated.map((item) => item.toJson()).toList(),
      );
    }
  }
}

final dispatchSyncProvider = FutureProvider<DispatchSyncService>((ref) async {
  final queue = await ref.watch(dispatchQueueProvider.future);
  return DispatchSyncService(
    api: ref.watch(dispatchApiProvider),
    queue: queue,
    cache: ref.watch(localCacheProvider),
  );
});
