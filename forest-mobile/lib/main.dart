import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/notifications/notification_service.dart';
import 'core/storage/hive_boxes.dart';
import 'core/storage/local_cache_service.dart';
import 'core/storage/seed_service.dart';
import 'core/storage/settings_providers.dart';
import 'core/storage/settings_store.dart';
import 'core/utils/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AppLogger.init();
  await Hive.initFlutter();
  await initializeDateFormatting('id_ID');

  final settingsBox = await Hive.openBox<dynamic>(HiveBoxes.settings);

  // Data contoh untuk Mode Lapangan pertama kali (hotspot, sensor, dispatch).
  final cache = LocalCacheService();
  await SeedService(cache).ensureSeeded();

  // Notifikasi lokal: aman gagal di lingkungan tanpa dukungan platform.
  await NotificationService.instance.initialize();

  runApp(
    ProviderScope(
      overrides: [
        settingsStoreProvider.overrideWithValue(SettingsStore(settingsBox)),
        localCacheProvider.overrideWithValue(cache),
      ],
      child: const ForestWatchApp(),
    ),
  );
}
