import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:forest_watch/features/auth/presentation/login_page.dart';

Future<void> _pumpLogin(WidgetTester tester) async {
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(home: LoginPage()),
    ),
  );
}

void main() {
  testWidgets('LoginPage menampilkan form lencana & PIN', (tester) async {
    await _pumpLogin(tester);

    expect(find.text('Masuk sebagai ranger'), findsOneWidget);
    expect(find.text('ID Lencana'), findsOneWidget);
    expect(find.text('PIN'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });

  testWidgets('LoginPage menampilkan pesan validasi saat field kosong',
      (tester) async {
    await _pumpLogin(tester);
    expect(find.byType(TextFormField), findsNWidgets(2));

    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.enterText(find.byType(TextFormField).last, '');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();

    expect(find.text('ID lencana wajib diisi.'), findsOneWidget);
    expect(find.text('PIN wajib diisi.'), findsOneWidget);
  });
}
