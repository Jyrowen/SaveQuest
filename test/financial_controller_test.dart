import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/financial_models.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late LocalAccountRepository repository;
  late AppController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    repository = LocalAccountRepository(
      preferences: preferences,
      passwordHasher: PasswordHasher(iterations: 10000),
    );
    controller = AppController(repository);
    await controller.register(
      displayName: 'Jay Santos',
      username: 'jaysaves',
      password: 'sample-password',
    );
    await controller.finishProfileSetup(displayName: 'Jay Santos');
  });

  test('financial records persist with exact centavo-derived balances', () async {
    final goal = await controller.createGoal(
      name: 'Emergency Fund',
      targetCentavos: 20000,
    );
    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 12345,
      category: 'Allowance',
      date: DateTime(2026, 3, 10),
      goalId: goal.id,
    );
    await controller.addTransaction(
      kind: TransactionKind.withdrawal,
      amountCentavos: 2345,
      category: 'Purchase',
      date: DateTime(2026, 3, 11),
      goalId: goal.id,
    );

    expect(controller.totalSavingsCentavos, 10000);
    expect(controller.savedForGoalCentavos(goal.id), 10000);
    final restored = (await repository.restoreSession())!;
    expect(restored.records.totalSavingsCentavos, 10000);
    expect(restored.records.savedForGoalCentavos(goal.id), 10000);
    expect(restored.records.transactions, hasLength(2));
  });

  test('rejects invalid withdrawal edits and deletions without changing records', () async {
    final goal = await controller.createGoal(
      name: 'Laptop',
      targetCentavos: 15000,
    );
    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 10000,
      category: 'Allowance',
      date: DateTime(2026, 3, 10),
      goalId: goal.id,
    );
    await controller.addTransaction(
      kind: TransactionKind.withdrawal,
      amountCentavos: 4000,
      category: 'Purchase',
      date: DateTime(2026, 3, 11),
      goalId: goal.id,
    );
    final withdrawal = controller.account!.records.transactions.last;

    await expectLater(
      controller.addTransaction(
        kind: TransactionKind.withdrawal,
        amountCentavos: 7000,
        category: 'Purchase',
        date: DateTime(2026, 3, 12),
      ),
      throwsA(isA<AccountRepositoryException>()),
    );
    await expectLater(
      controller.updateTransaction(
        transactionId: withdrawal.id,
        kind: TransactionKind.withdrawal,
        amountCentavos: 11000,
        category: 'Purchase',
        date: withdrawal.date,
        goalId: goal.id,
      ),
      throwsA(isA<AccountRepositoryException>()),
    );
    await expectLater(
      controller.deleteTransaction(
        controller.account!.records.transactions.first.id,
      ),
      throwsA(isA<AccountRepositoryException>()),
    );

    expect(controller.totalSavingsCentavos, 6000);
    expect(controller.savedForGoalCentavos(goal.id), 6000);
    expect(controller.account!.records.transactions, hasLength(2));
  });

  test('goal completion is derived and archive retains linked financial history', () async {
    final goal = await controller.createGoal(
      name: 'Emergency Fund',
      targetCentavos: 10000,
    );
    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 10000,
      category: 'Allowance',
      date: DateTime(2026, 3, 10),
      goalId: goal.id,
    );
    expect(
      controller.savedForGoalCentavos(goal.id) >=
          controller.account!.records.goals.first.targetCentavos,
      isTrue,
    );

    await controller.addTransaction(
      kind: TransactionKind.withdrawal,
      amountCentavos: 1,
      category: 'Purchase',
      date: DateTime(2026, 3, 11),
      goalId: goal.id,
    );
    expect(
      controller.savedForGoalCentavos(goal.id) <
          controller.account!.records.goals.first.targetCentavos,
      isTrue,
    );
    await controller.setGoalPaused(goal.id, isPaused: true);
    expect(controller.account!.records.goals.first.isPaused, isTrue);
    await controller.setGoalPaused(goal.id, isPaused: false);
    await controller.archiveGoal(goal.id);

    final records = controller.account!.records;
    expect(records.goals.single.isArchived, isTrue);
    expect(records.transactions, hasLength(2));
    expect(controller.totalSavingsCentavos, 9999);
    expect(controller.savedForGoalCentavos(goal.id), 0);
    expect(controller.availableSavingsCentavos, 9999);
    expect(records.allocationMovements.single.amountCentavos, 9999);
    await expectLater(
      controller.addTransaction(
        kind: TransactionKind.deposit,
        amountCentavos: 100,
        category: 'Allowance',
        date: DateTime(2026, 3, 12),
        goalId: goal.id,
      ),
      throwsA(isA<AccountRepositoryException>()),
    );
  });

  test('internal allocation and release preserve total and do not award deposit XP', () async {
    final goal = await controller.createGoal(
      name: 'Short-term goal',
      targetCentavos: 5000,
    );
    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 1000,
      category: 'Allowance',
      date: DateTime.now(),
    );
    final xpBeforeAllocation = controller.totalXp;
    final transactionCount = controller.account!.records.transactions.length;

    await expectLater(
      controller.allocateToGoals({goal.id: 1001}),
      throwsA(isA<AccountRepositoryException>()),
    );
    await controller.allocateToGoals({goal.id: 600});
    expect(controller.totalSavingsCentavos, 1000);
    expect(controller.availableSavingsCentavos, 400);
    expect(controller.allocatedSavingsCentavos, 600);
    expect(controller.savedForGoalCentavos(goal.id), 600);
    expect(controller.totalXp, xpBeforeAllocation);
    expect(
      controller.account!.records.transactions,
      hasLength(transactionCount),
    );

    await controller.releaseFromGoal(goalId: goal.id, amountCentavos: 250);
    expect(controller.totalSavingsCentavos, 1000);
    expect(controller.availableSavingsCentavos, 650);
    expect(controller.savedForGoalCentavos(goal.id), 350);
    expect(controller.totalXp, xpBeforeAllocation);

    await controller.archiveGoal(goal.id);
    expect(controller.totalSavingsCentavos, 1000);
    expect(controller.availableSavingsCentavos, 1000);
    expect(controller.allocatedSavingsCentavos, 0);
    expect(controller.savedForGoalCentavos(goal.id), 0);

    final restored = (await repository.restoreSession())!;
    expect(restored.records.allocationMovements, hasLength(3));
    expect(restored.records.totalSavingsCentavos, 1000);
  });

  test('unassigned withdrawals cannot spend goal-allocated savings', () async {
    final goal = await controller.createGoal(
      name: 'Protected goal',
      targetCentavos: 10000,
    );
    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 1000,
      category: 'Allowance',
      date: DateTime.now(),
      goalId: goal.id,
    );
    final before = controller.account!.records;

    await expectLater(
      controller.addTransaction(
        kind: TransactionKind.withdrawal,
        amountCentavos: 1,
        category: 'Purchase',
        date: DateTime.now(),
      ),
      throwsA(isA<AccountRepositoryException>()),
    );
    expect(controller.account!.records.transactions, before.transactions);
    expect(controller.totalSavingsCentavos, 1000);
    expect(controller.availableSavingsCentavos, 0);
  });

  test('edits and deletes recalculate totals', () async {
    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 5000,
      category: 'Allowance',
      date: DateTime(2026, 3, 10),
    );
    final transaction = controller.account!.records.transactions.single;
    await controller.updateTransaction(
      transactionId: transaction.id,
      kind: TransactionKind.deposit,
      amountCentavos: 2750,
      category: 'Gift',
      date: transaction.date,
    );
    expect(controller.totalSavingsCentavos, 2750);

    await controller.deleteTransaction(transaction.id);
    expect(controller.totalSavingsCentavos, 0);
    expect(controller.account!.records.transactions, isEmpty);
  });

  test('onboarding goal draft is used only after an explicit goal save', () async {
    final draftController = AppController(repository);
    await draftController.register(
      displayName: 'Alex Santos',
      username: 'alexsaves',
      password: 'sample-password',
    );
    await draftController.finishProfileSetup(
      displayName: 'Alex Santos',
      firstGoalName: 'Travel',
      firstGoalTargetCentavos: 250000,
    );
    expect(draftController.account!.records.goals, isEmpty);
    expect(draftController.account!.firstGoalDraftName, 'Travel');

    await draftController.createGoal(
      name: 'Travel',
      targetCentavos: 250000,
    );
    expect(draftController.account!.records.goals, hasLength(1));
    expect(draftController.account!.firstGoalDraftName, isNull);
    expect(draftController.account!.firstGoalDraftTargetCentavos, isNull);
  });
}
