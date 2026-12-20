import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forest_watch/core/config/app_config.dart';
import 'package:forest_watch/core/network/network_providers.dart';
import 'package:forest_watch/core/storage/hive_boxes.dart';
import 'package:forest_watch/core/storage/settings_providers.dart';
import 'package:forest_watch/core/storage/settings_store.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late Directory tempDir;
  late Box<dynamic> box;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('forest_watch_network_');
    Hive.init(tempDir.path);
  });

  setUp(() async {
    box = await Hive.openBox<dynamic>(HiveBoxes.settings);
    await box.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('dio memakai base URL default lalu dibuat ulang saat diubah', () async {
    final container = ProviderContainer(
      overrides: [settingsStoreProvider.overrideWithValue(SettingsStore(box))],
    );
    addTearDown(container.dispose);

    final first = container.read(dioProvider);
    expect(first.options.baseUrl, AppConfig.apiBaseUrl);

    await container
        .read(baseUrlControllerProvider.notifier)
        .update('http://192.168.1.5:8081/');

    final second = container.read(dioProvider);
    expect(identical(first, second), isFalse);
    expect(second.options.baseUrl, 'http://192.168.1.5:8081');
    expect(
      container.read(baseUrlControllerProvider),
      'http://192.168.1.5:8081',
    );
  });

  test('resetToDefault mengembalikan base URL default', () async {
    final container = ProviderContainer(
      overrides: [settingsStoreProvider.overrideWithValue(SettingsStore(box))],
    );
    addTearDown(container.dispose);
    final controller = container.read(baseUrlControllerProvider.notifier);

    await controller.update('http://10.1.1.1:8081');
    await controller.resetToDefault();

    expect(container.read(dioProvider).options.baseUrl, AppConfig.apiBaseUrl);
  });
}
