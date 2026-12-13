import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:savequest/app.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('goal and transaction flows update dashboard and history', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 895));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(
      LocalAccountRepository(
        preferences: preferences,
        passwordHasher: PasswordHasher(iterations: 10000),
      ),
    );
    await tester.runAsync(() async {
      await controller.register(
        displayName: 'Jay Santos',
        username: 'jaysaves',
        password: 'sample-password',
      );
      await controller.finishProfileSetup(displayName: 'Jay Santos');
    });
    await tester.pumpWidget(SaveQuestApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Total Savings'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Milestones'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ New Goal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Laptop');
    await tester.enterText(find.byType(TextFormField).at(1), '10.00');
    await tester.tap(find.text('Save Goal'));
    await tester.pumpAndSettle();
    expect(find.text('Laptop'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View goals'));
    await tester.pumpAndSettle();
    expect(find.text('Saved across goals'), findsOneWidget);
    expect(find.text('+ New Goal'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Add Savings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '20.25');
    await tester.enterText(find.byType(TextFormField).at(1), 'Allowance');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laptop').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Transaction'));
    await tester.pumpAndSettle();
    expect(controller.totalSavingsCentavos, 2025);
    expect(find.text('₱20.25'), findsNWidgets(2));

    await tester.tap(find.text('Laptop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Withdraw'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '10.50');
    await tester.enterText(find.byType(TextFormField).at(1), 'Purchase');
    await tester.tap(find.text('Save Transaction'));
    await tester.pumpAndSettle();
    expect(controller.totalSavingsCentavos, 975);
    expect(
      controller.savedForGoalCentavos(
        controller.account!.records.goals.single.id,
      ),
      975,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View all').last);
    await tester.tap(find.text('View all').last);
    await tester.pumpAndSettle();
    expect(find.text('Allowance'), findsOneWidget);
    await tester.tap(find.text('Withdrawals'));
    await tester.pumpAndSettle();
    expect(find.text('Purchase'), findsOneWidget);
    expect(find.text('Allowance'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Milestones'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laptop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive goal'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.text('Laptop'), findsOneWidget);
    await tester.tap(find.text('Laptop'));
    await tester.pumpAndSettle();
    expect(
      find.text('Archived goal · view-only. Financial history is preserved.'),
      findsOneWidget,
    );
    expect(find.text('Add Deposit'), findsNothing);
    expect(controller.account!.records.transactions, hasLength(2));
    expect(controller.totalSavingsCentavos, 975);
  });
}
