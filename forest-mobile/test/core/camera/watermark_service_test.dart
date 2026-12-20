import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';

import 'package:forest_watch/core/camera/watermark_service.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('addWatermark mempertahankan dimensi & menghasilkan JPEG valid', () {
    final source = img.Image(width: 320, height: 480);
    img.fill(source, color: img.ColorRgb8(10, 40, 20));

    final watermarked = WatermarkService.addWatermark(
      img.encodeJpg(source),
      capturedAt: DateTime(2026, 10, 20, 21, 50),
      latitude: -2.53421,
      longitude: 111.45231,
    );

    final decoded = img.decodeJpg(watermarked);
    expect(decoded, isNotNull);
    expect(decoded!.width, 320);
    expect(decoded.height, 480);
  });

  test('applyFromBytes menulis file jpg ke outputDir', () async {
    final tempDir = await Directory.systemTemp.createTemp('fw_watermark_');
    addTearDown(() => tempDir.delete(recursive: true));

    final source = img.Image(width: 200, height: 300);
    img.fill(source, color: img.ColorRgb8(90, 90, 90));

    final path = await const WatermarkService().applyFromBytes(
      img.encodeJpg(source),
      capturedAt: DateTime(2026, 10, 20, 21, 50),
      latitude: -2.53421,
      longitude: 111.45231,
      outputDir: tempDir,
    );

    final file = File(path);
    expect(file.existsSync(), isTrue);
    expect(path.endsWith('.jpg'), isTrue);
    expect(await file.length(), greaterThan(0));
  });
}
