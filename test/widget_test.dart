import 'package:falcim/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tema yüklenir ve temel widget çizilir', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFalcimTheme(),
        home: const Scaffold(body: Center(child: Text('Falcım'))),
      ),
    );
    expect(find.text('Falcım'), findsOneWidget);
  });
}
