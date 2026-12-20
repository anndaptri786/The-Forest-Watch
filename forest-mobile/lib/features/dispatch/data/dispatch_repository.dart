import 'package:uuid/uuid.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/cache_keys.dart';
import '../../../core/storage/hive_boxes.dart';
import '../../../core/storage/local_cache_service.dart';
import '../../auth/domain/ranger_profile.dart';
import '../domain/dispatch_task.dart';
import 'dispatch_api.dart';
import 'dispatch_queue.dart';

/// Akses data tugas dispatch dengan cache lokal dan antrean aksi offline.
class DispatchRepository {
  DispatchRepository({
    required this.api,
    required this.cache,
    required this.queue,
  });

  final DispatchApi api;
  final LocalCacheService cache;
  final Future<DispatchQueue> Function() queue;

  Future<List<DispatchTask>> list({
    String? rangerId,
    bool forceCache = false,
  }) async {
    final key = CacheKeys.dispatchList(rangerId);
    if (forceCache) {
      final cached = await _cachedList(rangerId);
      if (cached != null) return cached;
    }
    try {
      final items = await api.list(rangerId: rangerId);
      await cache.write(
        HiveBoxes.dispatchCache,
        key,
        items.map((item) => item.toJson()).toList(),
      );
      if (rangerId == null) {
        await _mergeIntoAll(items);
      }
      return items;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedList(rangerId);
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<List<DispatchTask>?> _cachedList(String? rangerId) async {
    final entry = await cache.read(
          HiveBoxes.dispatchCache,
          CacheKeys.dispatchList(rangerId),
        ) ??
        await cache.read(HiveBoxes.dispatchCache, CacheKeys.dispatchListAll);
    if (entry == null) return null;
    final items = _parseList(entry.data);
    if (rangerId == null) return items;
    return items.where((item) => item.rangerId == rangerId).toList();
  }

  Future<DispatchTask> detail(
    String dispatchId, {
    bool forceCache = false,
  }) async {
    if (forceCache) {
      final cached = await _cachedDetail(dispatchId);
      if (cached != null) return cached;
    }
    try {
      final task = await api.detail(dispatchId);
      await _storeTask(task);
      return task;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedDetail(dispatchId);
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<DispatchTask?> _cachedDetail(String dispatchId) async {
    final entry = await cache.read(
      HiveBoxes.dispatchCache,
      CacheKeys.dispatchDetail(dispatchId),
    );
    final json = entry?.data;
    if (json is! Map) return null;
    return DispatchTask.fromJson(Map<String, dynamic>.from(json));
  }

  Future<DispatchTask> accept(String dispatchId) =>
      _action(dispatchId, 'accept');

  Future<DispatchTask> decline(String dispatchId, {String? notes}) =>
      _action(dispatchId, 'decline', notes: notes);

  Future<DispatchTask> enRoute(String dispatchId) =>
      _action(dispatchId, 'en-route');

  Future<DispatchTask> complete(
    String dispatchId, {
    String? notes,
    String? reportId,
  }) =>
      _action(dispatchId, 'complete', notes: notes, reportId: reportId);

  Future<DispatchTask> cancel(String dispatchId, {String? notes}) =>
      _action(dispatchId, 'cancel', notes: notes);

  Future<DispatchTask> create({
    required String hotspotId,
    String? rangerId,
    String? notes,
  }) async {
    final task = await api.create(
      hotspotId: hotspotId,
      rangerId: rangerId,
      notes: notes,
    );
    await _storeTask(task);
    return task;
  }

  Future<List<RangerProfile>> rangers({bool forceCache = false}) async {
    if (forceCache) {
      final cached = await _cachedRangers();
      if (cached != null) return cached;
    }
    try {
      final items = await api.rangers();
      await cache.write(
        HiveBoxes.dispatchCache,
        CacheKeys.rangerDirectory,
        items.map((item) => item.toJson()).toList(),
      );
      return items;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final cached = await _cachedRangers();
      if (cached == null) throw OfflineCacheMissException();
      return cached;
    }
  }

  Future<List<RangerProfile>?> _cachedRangers() async {
    final entry = await cache.read(
      HiveBoxes.dispatchCache,
      CacheKeys.rangerDirectory,
    );
    final data = entry?.data;
    if (data is! List) return null;
    return data
        .whereType<Map>()
        .map((item) => RangerProfile.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<DispatchTask> _action(
    String dispatchId,
    String action, {
    String? notes,
    String? reportId,
  }) async {
    final clientActionId = const Uuid().v4();
    try {
      final task = await api.action(
        dispatchId,
        action,
        notes: notes,
        reportId: reportId,
        clientActionId: clientActionId,
      );
      await _storeTask(task);
      return task;
    } on ApiException catch (error) {
      if (!isOfflineFallbackError(error)) rethrow;
      final entry = await cache.read(
        HiveBoxes.dispatchCache,
        CacheKeys.dispatchDetail(dispatchId),
      );
      final json = entry?.data;
      if (json is! Map) rethrow;
      final cached = DispatchTask.fromJson(Map<String, dynamic>.from(json));
      final queueStore = await queue();
      await queueStore.add(
        PendingDispatchAction(
          id: clientActionId,
          dispatchId: dispatchId,
          action: action,
          notes: notes,
          reportId: reportId,
          createdAt: DateTime.now(),
        ),
      );
      final optimistic = _applyLocalAction(
        cached,
        action,
        notes: notes,
        reportId: reportId,
      );
      await _storeTask(optimistic);
      return optimistic;
    }
  }

  DispatchTask _applyLocalAction(
    DispatchTask task,
    String action, {
    String? notes,
    String? reportId,
  }) {
    final now = DateTime.now();
    final updated = switch (action) {
      'accept' => task.copyWith(
          status: DispatchStatus.accepted,
          acceptedAt: now,
          notes: notes,
        ),
      'decline' => task.copyWith(
          status: DispatchStatus.declined,
          closedAt: now,
          notes: notes,
        ),
      'en-route' => task.copyWith(
          status: DispatchStatus.enRoute,
          startedAt: now,
          notes: notes,
        ),
      'complete' => task.copyWith(
          status: DispatchStatus.completed,
          completedAt: now,
          closedAt: now,
          reportId: reportId,
          notes: notes,
        ),
      'cancel' => task.copyWith(
          status: DispatchStatus.cancelled,
          closedAt: now,
          notes: notes,
        ),
      _ => task,
    };
    return updated;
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
      final items = _parseList(entry?.data);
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
      if (changed) {
        await cache.write(
          HiveBoxes.dispatchCache,
          key,
          updated.map((item) => item.toJson()).toList(),
        );
      }
    }
  }

  Future<void> _mergeIntoAll(List<DispatchTask> items) async {
    final entry = await cache.read(
      HiveBoxes.dispatchCache,
      CacheKeys.dispatchListAll,
    );
    final merged = <String, DispatchTask>{
      for (final item in _parseList(entry?.data)) item.dispatchId: item,
      for (final item in items) item.dispatchId: item,
    }.values.toList();
    await cache.write(
      HiveBoxes.dispatchCache,
      CacheKeys.dispatchListAll,
      merged.map((item) => item.toJson()).toList(),
    );
  }

  List<DispatchTask> _parseList(Object? data) {
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => DispatchTask.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
