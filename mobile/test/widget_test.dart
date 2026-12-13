import 'package:flutter_test/flutter_test.dart';
import 'package:myday_mobile/core/database/app_database.dart';
import 'package:myday_mobile/main.dart';
import 'package:myday_mobile/services/auth_service.dart';

void main() {
  setUpAll(() {
    AppDatabase.instance.configureForTesting();
  });

  testWidgets('MyDay launches straight into Offline Personal Mode with My Job tab', (WidgetTester tester) async {
    AuthService().enterOfflineMode();

    await tester.pumpWidget(const MyDayMobileApp());
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();

    // Opens directly in MainShell without requiring server/PHP login
    expect(find.text('Today'), findsWidgets);
    expect(find.text('My Job'), findsOneWidget);

    // Switch to My Job tab
    await tester.tap(find.text('My Job'));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();

    expect(find.text('My Job • ABA Small Business Loan Pipeline'), findsOneWidget);
    expect(find.text('New Lead'), findsOneWidget);
  });
}
