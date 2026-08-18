import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_alert_app/main.dart';

void main() {
  testWidgets('AuthScreen renders English sign-in UI',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StockAdviceApp());

    expect(find.text('Stock Advice'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign In'), findsOneWidget);
  });
}
