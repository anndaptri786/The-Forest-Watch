import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../utils/formatters.dart';

/// Generator watermark foto bukti (PRD F-05).
///
/// Watermark (waktu, tanggal, koordinat) dibakar langsung ke pixel gambar
/// sehingga tetap terlihat walau file dipindah atau diunggah ke server.
class WatermarkService {
  const WatermarkService();

  /// Terapkan watermark ke [bytes] lalu simpan sebagai file JPEG.
  ///
  /// [outputDir] dipakai oleh unit test; di aplikasi memakai folder dokumen
  /// privat aplikasi.
  Future<String> applyFromBytes(
    List<int> bytes, {
    required DateTime capturedAt,
    required double latitude,
    required double longitude,
    Directory? outputDir,
  }) async {
    final encoded = addWatermark(
      bytes,
      capturedAt: capturedAt,
      latitude: latitude,
      longitude: longitude,
    );
    final dir = outputDir ?? await _defaultOutputDir();
    final file = File(
      '${dir.path}${Platform.pathSeparator}'
      'foto_${capturedAt.millisecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(encoded, flush: true);
    return file.path;
  }

  /// Terapkan watermark dari file sumber (mis. hasil `takePicture`).
  Future<String> applyFromFile(
    String sourcePath, {
    required DateTime capturedAt,
    required double latitude,
    required double longitude,
    Directory? outputDir,
  }) async {
    final bytes = await File(sourcePath).readAsBytes();
    return applyFromBytes(
      bytes,
      capturedAt: capturedAt,
      latitude: latitude,
      longitude: longitude,
      outputDir: outputDir,
    );
  }

  Future<Directory> _defaultOutputDir() async {
    final documents = await getApplicationDocumentsDirectory();
    final dir = Directory(
      '${documents.path}${Platform.pathSeparator}report_photos',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Menggambar watermark pada buffer gambar (murni, dapat diuji tanpa IO).
  static Uint8List addWatermark(
    List<int> sourceBytes, {
    required DateTime capturedAt,
    required double latitude,
    required double longitude,
  }) {
    final image = img.decodeImage(Uint8List.fromList(sourceBytes));
    if (image == null) {
      throw const FormatException('Foto tidak dapat dibaca.');
    }

    final barHeight = (image.height * 0.13).round().clamp(110, 340);
    img.fillRect(
      image,
      x1: 0,
      y1: image.height - barHeight,
      x2: image.width,
      y2: image.height,
      color: img.ColorRgba8(0, 0, 0, 168),
    );

    final font = image.width >= 900 ? img.arial48 : img.arial24;
    final lineGap = font.lineHeight.toInt() + 6;
    var y = image.height - barHeight + 10;

    void line(String text, img.Color color) {
      img.drawString(image, text, font: font, x: 16, y: y, color: color);
      y += lineGap;
    }

    line('The Forest Watch', img.ColorRgb8(255, 255, 255));
    line(AppFormatters.dateTimeId(capturedAt), img.ColorRgb8(230, 230, 230));
    line(
      AppFormatters.coordinate(latitude, longitude),
      img.ColorRgb8(230, 230, 230),
    );

    return img.encodeJpg(image, quality: 90);
  }
}
