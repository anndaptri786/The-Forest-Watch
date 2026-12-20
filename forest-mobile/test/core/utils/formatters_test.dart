import 'package:flutter_test/flutter_test.dart';
import 'package:forest_watch/core/utils/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('dateId memakai nama bulan Indonesia', () {
    expect(AppFormatters.dateId(DateTime(2026, 10, 20)), '20 Okt 2026');
  });

  test('coordinate menampilkan arah LS/BT', () {
    expect(
      AppFormatters.coordinate(-2.53421, 111.45231),
      '2.53421° LS, 111.45231° BT',
    );
  });

  test('latitude memakai LU untuk nilai positif', () {
    expect(AppFormatters.latitude(1.5), '1.50000° LU');
  });
}
