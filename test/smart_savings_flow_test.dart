import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/financial_models.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/screens/goal_details_screen.dart';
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
    await tester.enterText(
      find.byKey(const Key('round-up-expense')),
      '100.001',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid amount with at most two decimal places.'),
      findsOneWidget,
    );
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

  testWidgets('goal allocation and release validate, confirm, and report', (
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
        displayName: 'Allocation Saver',
        username: 'allocationsaver',
        password: 'sample-password',
      );
      await controller.finishProfileSetup(displayName: 'Allocation Saver');
      goal = await controller.createGoal(name: 'Travel', targetCentavos: 10000);
      await controller.addTransaction(
        kind: TransactionKind.deposit,
        amountCentavos: 2000,
        category: 'Allowance',
        date: DateTime.now(),
      );
    });
    final totalBeforeMovement = controller.totalSavingsCentavos;
    final xpBeforeMovement = controller.totalXp;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(home: GoalDetailsScreen(goalId: goal.id)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Allocate'));
    await tester.tap(find.text('Allocate'));
    await tester.pumpAndSettle();
    expect(find.text('Available · ₱20.00'), findsOneWidget);
    expect(
      find.text(
        'Moves available savings into this goal. Total savings and deposit XP do not change.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, '25.00');
    await tester.tap(find.text('Review allocation'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an amount from ₱0.01 to ₱20.00.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '15.00');
    await tester.tap(find.text('Review allocation'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm allocation'), findsOneWidget);
    await tester.tap(find.text('Confirm allocation'));
    await tester.pumpAndSettle();
    expect(find.text('₱15.00 allocated to Travel.'), findsOneWidget);
    expect(controller.totalSavingsCentavos, totalBeforeMovement);
    expect(controller.availableSavingsCentavos, 500);
    expect(controller.savedForGoalCentavos(goal.id), 1500);
    expect(controller.totalXp, xpBeforeMovement);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Release'));
    await tester.tap(find.text('Release'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '5.00');
    await tester.tap(find.text('Review release'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm release'), findsOneWidget);
    await tester.tap(find.text('Confirm release'));
    await tester.pumpAndSettle();
    expect(find.text('₱5.00 released to available savings.'), findsOneWidget);
    expect(controller.totalSavingsCentavos, totalBeforeMovement);
    expect(controller.availableSavingsCentavos, 1000);
    expect(controller.savedForGoalCentavos(goal.id), 1000);
    expect(controller.totalXp, xpBeforeMovement);
  });
}
