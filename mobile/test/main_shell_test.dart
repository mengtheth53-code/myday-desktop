import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myday_mobile/core/database/app_database.dart';
import 'package:myday_mobile/core/theme/app_theme.dart';
import 'package:myday_mobile/screens/main_shell.dart';

void main() {
  setUpAll(() {
    AppDatabase.instance.configureForTesting();
  });

  testWidgets('MainShell renders navigation destinations including My Job and switches tabs', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const MainShell(),
      ),
    );
    await tester.pump();

    // Verify Navigation destinations exist
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('My Job'), findsOneWidget);
    expect(find.text('Social'), findsOneWidget);

    // Tap "Tasks" navigation tab
    await tester.tap(find.text('Tasks'));
    await tester.pump();

    // Tap "Habits" navigation tab
    await tester.tap(find.text('Habits'));
    await tester.pump();

    // Tap "Goals" navigation tab
    await tester.tap(find.text('Goals'));
    await tester.pump();

    // Tap "My Job" navigation tab
    await tester.tap(find.text('My Job'));
    await tester.pump();
  });
}
