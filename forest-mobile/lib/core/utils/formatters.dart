import 'package:intl/intl.dart';

/// Helper format tanggal & koordinat bergaya Indonesia.
///
/// Membutuhkan `initializeDateFormatting('id_ID')` — sudah dipanggil di main().
abstract final class AppFormatters {
  static final DateFormat _date = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _time = DateFormat('HH:mm', 'id_ID');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy HH:mm', 'id_ID');

  static String dateId(DateTime value) => _date.format(value.toLocal());

  static String timeId(DateTime value) => _time.format(value.toLocal());

  static String dateTimeId(DateTime value) => _dateTime.format(value.toLocal());

  /// Contoh: `2.53421° LS` (Lintang Selatan) atau `1.20000° LU`.
  static String latitude(double lat) =>
      '${lat.abs().toStringAsFixed(5)}° ${lat < 0 ? 'LS' : 'LU'}';

  /// Contoh: `111.45231° BT` (Bujur Timur) atau `100.00000° BB`.
  static String longitude(double lon) =>
      '${lon.abs().toStringAsFixed(5)}° ${lon < 0 ? 'BB' : 'BT'}';

  static String coordinate(double lat, double lon) =>
      '${latitude(lat)}, ${longitude(lon)}';
}
