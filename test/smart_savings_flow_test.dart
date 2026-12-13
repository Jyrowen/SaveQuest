import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/financial_models.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/state/app_controller.dart';
import 'package:savequest/widgets/savings_charts.dart';
import 'package:savequest/widgets/smart_savings_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('round-up becomes a deposit only after explicit confirmation', (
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
        displayName: 'Round-up Saver',
        username: 'roundupsaver',
        password: 'sample-password',
      );
      await controller.finishProfileSetup(displayName: 'Round-up Saver');
    });

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SmartSavingsInsights(
                records: controller.account!.records,
                onPlanAllocation: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Smart savings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('round-up-expense')));
    await tester.enterText(find.byKey(const Key('round-up-expense')), '100.01');
    await tester.pumpAndSettle();

    expect(find.text('Suggested savings · ₱9.99'), findsOneWidget);
    await tester.tap(find.text('Confirm set-aside amount'));
    await tester.pumpAndSettle();
    expect(controller.account!.records.transactions, isEmpty);

    await tester.tap(find.text('I set it aside'));
    await tester.pumpAndSettle();
    expect(controller.account!.records.transactions, hasLength(1));
    expect(controller.account!.records.transactions.single.amountCentavos, 999);
    expect(
      controller.account!.records.transactions.single.category,
      'Round-up savings',
    );
    expect(controller.totalXp, 0);
  });

  testWidgets('allocation plan previews and confirms an internal movement', (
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
    late SavingsGoal goal;
    await tester.runAsync(() async {
      await controller.register(
        displayName: 'Planner Saver',
        username: 'plannersaver',
        password: 'sample-password',
      );
      await controller.finishProfileSetup(displayName: 'Planner Saver');
      goal = await controller.createGoal(name: 'Travel', targetCentavos: 20000);
      await controller.addTransaction(
        kind: TransactionKind.deposit,
        amountCentavos: 10000,
        category: 'Allowance',
        date: DateTime.now(),
      );
    });
    final xpBeforeAllocation = controller.totalXp;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SmartSavingsInsights(
                records: controller.account!.records,
                onPlanAllocation: () => showAllocationPlanner(
                  tester.element(find.byType(SmartSavingsInsights)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Smart savings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Plan goal allocations'));
    await tester.tap(find.text('Plan goal allocations'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('allocation-priority-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Travel').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview plan'));
    await tester.pumpAndSettle();

    expect(controller.savedForGoalCentavos(goal.id), 0);
    expect(find.text('₱50.00'), findsNWidgets(2));
    await tester.tap(find.text('Confirm allocation'));
    await tester.pumpAndSettle();
    expect(controller.savedForGoalCentavos(goal.id), 0);
    await tester.tap(find.text('Apply allocation'));
    await tester.pumpAndSettle();

    expect(controller.totalSavingsCentavos, 10000);
    expect(controller.availableSavingsCentavos, 5000);
    expect(controller.savedForGoalCentavos(goal.id), 5000);
    expect(controller.totalXp, xpBeforeAllocation);
  });
}
