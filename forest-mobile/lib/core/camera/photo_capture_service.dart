import 'package:image/image.dart' as img;

import 'watermark_service.dart';

/// Sumber foto bukti.
///
/// Di perangkat memakai kamera in-app; pada integration test memakai foto
/// sintetis (`--dart-define=FAKE_CAMERA=true`) agar alur tetap melewati
/// pipeline watermark dan upload multipart yang sama.
class PhotoCaptureService {
  const PhotoCaptureService(this.watermark);

  final WatermarkService watermark;

  /// Foto simulasi 720x1280 dengan penanda jelas.
  Future<String> fakeCapture({
    required DateTime capturedAt,
    required double latitude,
    required double longitude,
  }) async {
    final image = img.Image(width: 720, height: 1280);
    img.fill(image, color: img.ColorRgb8(27, 94, 32));
    img.drawString(
      image,
      'FOTO',
      font: img.arial48,
      x: 300,
      y: 540,
      color: img.ColorRgb8(255, 255, 255),
    );
    img.drawString(
      image,
      'SIMULASI',
      font: img.arial48,
      x: 220,
      y: 600,
      color: img.ColorRgb8(255, 255, 255),
    );
    return watermark.applyFromBytes(
      img.encodeJpg(image, quality: 85),
      capturedAt: capturedAt,
      latitude: latitude,
      longitude: longitude,
    );
  }
}
