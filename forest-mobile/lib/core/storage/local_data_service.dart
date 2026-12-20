import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

import 'hive_boxes.dart';

/// Menghapus data lokal yang dapat dibuat ulang (F-09).
///
/// Token sesi sengaja tidak dihapus — logout ditangani terpisah agar
/// ranger tetap dapat memilih salah satu tindakan.
class LocalDataService {
  /// Mengosongkan outbox, cache hotspot/laporan, dan foto lokal.
  ///
  /// Mengembalikan perkiraan jumlah item yang dihapus.
  Future<int> clearLocalData() async {
    var removed = 0;
    for (final name in const [
      HiveBoxes.outbox,
      HiveBoxes.hotspotsCache,
      HiveBoxes.reportsCache,
      HiveBoxes.dispatchCache,
      HiveBoxes.dispatchQueue,
      HiveBoxes.sensorCache,
      HiveBoxes.predictionCache,
      HiveBoxes.dashboardCache,
      HiveBoxes.rangerProfile,
      HiveBoxes.metaCache,
    ]) {
      final box = Hive.isBoxOpen(name)
          ? Hive.box<dynamic>(name)
          : await Hive.openBox<dynamic>(name);
      removed += box.length;
      await box.clear();
    }

    final documents = await getApplicationDocumentsDirectory();
    final photos = Directory(
      '${documents.path}${Platform.pathSeparator}report_photos',
    );
    if (await photos.exists()) {
      removed += await photos.list().length;
      await photos.delete(recursive: true);
    }
    return removed;
  }
}

final localDataServiceProvider =
    Provider<LocalDataService>((ref) => LocalDataService());
