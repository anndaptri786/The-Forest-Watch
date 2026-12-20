import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'photo_capture_service.dart';
import 'watermark_service.dart';

final watermarkServiceProvider = Provider<WatermarkService>(
  (ref) => const WatermarkService(),
);

final photoCaptureServiceProvider = Provider<PhotoCaptureService>(
  (ref) => PhotoCaptureService(ref.watch(watermarkServiceProvider)),
);
