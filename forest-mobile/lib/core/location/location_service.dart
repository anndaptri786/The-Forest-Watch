import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Titik GPS yang siap ditampilkan/dikirim.
class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracyM;
  final DateTime capturedAt;
}

/// Kegagalan pengambilan lokasi dengan pesan siap tampil.
class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => 'LocationException: $message';
}

/// Pembungkus Geolocator: izin, status GPS, dan posisi terkini.
class LocationService {
  /// Aktifkan lewat `--dart-define=FAKE_LOCATION=true` untuk E2E indoor.
  static const bool useFakeLocation = bool.fromEnvironment('FAKE_LOCATION');

  Future<GeoPoint> currentPosition() async {
    if (useFakeLocation) {
      return GeoPoint(
        latitude: -2.53421,
        longitude: 111.45231,
        accuracyM: 5,
        capturedAt: DateTime.now(),
      );
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        'Layanan lokasi (GPS) tidak aktif. Aktifkan GPS lalu coba lagi.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
        'Izin lokasi ditolak. GPS diperlukan untuk melaporkan titik kejadian.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan aplikasi.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
      return GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
        capturedAt: position.timestamp,
      );
    } on TimeoutException {
      throw const LocationException(
        'GPS belum mendapatkan sinyal. Coba lagi di area terbuka.',
      );
    } on LocationServiceDisabledException {
      throw const LocationException(
        'Layanan lokasi (GPS) tidak aktif. Aktifkan GPS lalu coba lagi.',
      );
    }
  }
}
