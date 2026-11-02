import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:profzone/main.dart';

void main() {
  testWidgets('App starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const ProfZoneApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
