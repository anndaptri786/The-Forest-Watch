import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forest_watch/core/config/app_config.dart';
import 'package:forest_watch/core/storage/hive_boxes.dart';
import 'package:forest_watch/core/storage/settings_store.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late Directory tempDir;
  late Box<dynamic> box;
  late SettingsStore store;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('forest_watch_settings_');
    Hive.init(tempDir.path);
  });

  setUp(() async {
    box = await Hive.openBox<dynamic>(HiveBoxes.settings);
    await box.clear();
    store = SettingsStore(box);
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('base URL default mengikuti AppConfig', () {
    expect(store.baseUrl, AppConfig.apiBaseUrl);
    expect(store.isDefaultBaseUrl, isTrue);
  });

  test('saveBaseUrl menormalkan garis miring di akhir', () async {
    await store.saveBaseUrl('http://192.168.1.5:8081//');

    expect(store.baseUrl, 'http://192.168.1.5:8081');
    expect(store.isDefaultBaseUrl, isFalse);
  });

  test('resetBaseUrl kembali ke default', () async {
    await store.saveBaseUrl('http://10.1.1.1:8081');

    await store.resetBaseUrl();

    expect(store.baseUrl, AppConfig.apiBaseUrl);
    expect(store.isDefaultBaseUrl, isTrue);
  });

  test('validateBaseUrl menerima http/https lengkap saja', () {
    expect(SettingsStore.validateBaseUrl(''), isNotNull);
    expect(SettingsStore.validateBaseUrl('ftp://server'), isNotNull);
    expect(SettingsStore.validateBaseUrl('192.168.1.5:8081'), isNotNull);
    expect(SettingsStore.validateBaseUrl('http://'), isNotNull);
    expect(SettingsStore.validateBaseUrl('http://192.168.1.5:8081'), isNull);
    expect(SettingsStore.validateBaseUrl('https://api.contoh.id'), isNull);
  });

  test('watch memancarkan event saat pengaturan berubah', () async {
    final events = <void>[];
    final subscription = store.watch().listen(events.add);

    await store.saveBaseUrl('http://10.1.1.1:8081');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(events, isNotEmpty);
    await subscription.cancel();
  });
}
