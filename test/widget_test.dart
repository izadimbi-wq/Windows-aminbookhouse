import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aminbookhouse/app.dart';

void main() {
  testWidgets('Aminbookhouse application builds its MaterialApp', (tester) async {
    await tester.pumpWidget(const AminbookhouseApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
