import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Logger global aplikasi (debug aktif, release senyap).
///
/// Aman dipakai tanpa memanggil [init] — instance dibuat otomatis saat
/// pertama kali dibutuhkan (mis. dari integration test yang tidak menjalankan
/// `main()` aplikasi).
abstract final class AppLogger {
  static Logger? _instance;

  static void init() {
    _instance ??= _create();
  }

  static Logger get log => _instance ??= _create();

  static Logger _create() => Logger(
        printer: PrettyPrinter(
          methodCount: 0,
          errorMethodCount: 8,
          lineLength: 100,
          colors: false,
          dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
        ),
        level: kReleaseMode ? Level.warning : Level.debug,
      );
}
