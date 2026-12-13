import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/financial_models.dart';
import 'package:savequest/data/local_account.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/data/smart_savings.dart';
import 'package:savequest/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('old records load without allocation data and migrate safely', () {
    final goal = SavingsGoal(
      id: 'legacy-goal',
      name: 'Travel',
      targetCentavos: 20000,
      createdAt: DateTime(2026, 1, 1),
    );
    final oldRecords = AccountRecords(
      goals: [goal],
      transactions: [
        SavingsTransaction(
          id: 'legacy-deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 10000,
          category: 'Allowance',
          date: DateTime(2026, 1, 2),
          goalId: goal.id,
        ),
        SavingsTransaction(
          id: 'legacy-withdrawal',
          kind: TransactionKind.withdrawal,
          amountCentavos: 5000,
          category: 'Purchase',
          date: DateTime(2026, 1, 3),
        ),
      ],
    );
    final legacyJson =
        jsonDecode(jsonEncode(oldRecords.toJson())) as Map<String, dynamic>
          ..remove('allocationMovements');
    final restored = AccountRecords.fromJson(legacyJson);

    expect(restored.allocationMovements, isEmpty);
    expect(restored.availableSavingsCentavos, -5000);
    final migrated = restored.migrateLegacyAllocations(DateTime(2026, 2, 1));
    expect(migrated.totalSavingsCentavos, 5000);
    expect(migrated.savedForGoalCentavos(goal.id), 5000);
    expect(migrated.availableSavingsCentavos, 0);
    expect(migrated.transactions, hasLength(2));
    expect(migrated.allocationMovements.single.source, AllocationMovementSource.migration);
    expect(
      identical(
        migrated,
        migrated.migrateLegacyAllocations(DateTime(2026, 2, 2)),
      ),
      isTrue,
    );
  });

  test('legacy archived goals are released without deleting transactions', () {
    final goal = SavingsGoal(
      id: 'archived-goal',
      name: 'Old goal',
      targetCentavos: 10000,
      createdAt: DateTime(2026, 1, 1),
      isArchived: true,
    );
    final records = AccountRecords(
      goals: [goal],
      transactions: [
        SavingsTransaction(
          id: 'archived-deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 4000,
          category: 'Gift',
          date: DateTime(2026, 1, 2),
          goalId: goal.id,
        ),
      ],
    );
    final migrated = records.migrateLegacyAllocations(DateTime(2026, 2, 1));

    expect(migrated.totalSavingsCentavos, 4000);
    expect(migrated.availableSavingsCentavos, 4000);
    expect(migrated.savedForGoalCentavos(goal.id), 0);
    expect(migrated.transactions, hasLength(1));
    expect(migrated.allocationMovements.single.source, AllocationMovementSource.archive);
  });

  test('restoring an older account persists its allocation migration', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = LocalAccountRepository(
      preferences: preferences,
      passwordHasher: PasswordHasher(iterations: 10000),
    );
    final firstController = AppController(repository);
    await firstController.register(
      displayName: 'Legacy Saver',
      username: 'legacysaver',
      password: 'sample-password',
    );
    await firstController.finishProfileSetup(displayName: 'Legacy Saver');
    final account = firstController.account!;
    final goal = _goal('old-goal', 'Old goal', 10000);
    final legacyRecords = AccountRecords(
      goals: [goal],
      transactions: [
        SavingsTransaction(
          id: 'old-deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 10000,
          category: 'Allowance',
          date: DateTime(2026, 1, 2),
          goalId: goal.id,
        ),
        SavingsTransaction(
          id: 'old-withdrawal',
          kind: TransactionKind.withdrawal,
          amountCentavos: 5000,
          category: 'Purchase',
          date: DateTime(2026, 1, 3),
        ),
      ],
    );
    final legacyJson =
        jsonDecode(jsonEncode(legacyRecords.toJson())) as Map<String, dynamic>
          ..remove('allocationMovements');
    final root =
        jsonDecode(
              preferences.getString(LocalAccountRepository.storageKey)!,
            )
            as Map<String, dynamic>;
    (root['accounts'] as Map<String, dynamic>)[account.id]['records'] =
        legacyJson;
    await preferences.setString(
      LocalAccountRepository.storageKey,
      jsonEncode(root),
    );

    final restoredController = AppController(
      repository,
      clock: () => DateTime(2026, 2, 1),
    );
    await restoredController.initialize();

    expect(restoredController.totalSavingsCentavos, 5000);
    expect(restoredController.availableSavingsCentavos, 0);
    expect(restoredController.savedForGoalCentavos(goal.id), 5000);
    expect(restoredController.account!.records.transactions, hasLength(2));
    expect(
      restoredController.account!.records.allocationMovements.single.source,
      AllocationMovementSource.migration,
    );
    final persisted = (await repository.restoreSession())!;
    expect(persisted.records.allocationMovements, hasLength(1));
  });

  test('presets cap allocations at goal targets and preserve the remainder', () {
    final records = _records(
      available: 10000,
      goals: [
        _goal('priority', 'Priority', 2000),
        _goal('secondary', 'Secondary', 1500),
      ],
    );
    final preview = previewGoalAllocation(
      records: records,
      priorityGoalId: 'priority',
      secondaryGoalId: 'secondary',
      percentages: AllocationPercentages.forPreset(
        AllocationPresetType.balanced,
      ),
    );

    expect(preview.allocations, {'priority': 2000, 'secondary': 1500});
    expect(preview.totalAllocatedCentavos, 3500);
    expect(preview.availableAfterCentavos, 6500);
    expect(records.totalSavingsCentavos, 10000);
  });

  test('custom percentages round down to whole centavos and reject invalid goals', () {
    final records = _records(
      available: 10001,
      goals: [_goal('priority', 'Priority', 20000)],
    );
    final preview = previewGoalAllocation(
      records: records,
      priorityGoalId: 'priority',
      secondaryGoalId: null,
      percentages: const AllocationPercentages(priority: 33, secondary: 0),
    );
    expect(preview.allocations['priority'], 3300);
    expect(preview.availableAfterCentavos, 6701);

    expect(
      () => previewGoalAllocation(
        records: records,
        priorityGoalId: 'priority',
        secondaryGoalId: 'priority',
        percentages: const AllocationPercentages(priority: 50, secondary: 30),
      ),
      throwsArgumentError,
    );
    expect(
      () => previewGoalAllocation(
        records: records,
        priorityGoalId: 'missing',
        secondaryGoalId: null,
        percentages: const AllocationPercentages(priority: 50, secondary: 0),
      ),
      throwsArgumentError,
    );
  });

  test('completed goals cannot receive preset allocations', () {
    final goal = _goal('complete', 'Complete', 5000);
    final records = _records(
      available: 1000,
      goals: [goal],
      goalTransactions: [
        SavingsTransaction(
          id: 'goal-saved',
          kind: TransactionKind.deposit,
          amountCentavos: 5000,
          category: 'Gift',
          date: DateTime(2026, 5, 1),
          goalId: goal.id,
        ),
      ],
    );

    expect(
      () => previewGoalAllocation(
        records: records,
        priorityGoalId: goal.id,
        secondaryGoalId: null,
        percentages: const AllocationPercentages(priority: 100, secondary: 0),
      ),
      throwsArgumentError,
    );
  });

  test('goal suggestions use inclusive calendar days and handle no deadline', () {
    final now = DateTime(2026, 12, 13, 17);
    final goal = SavingsGoal(
      id: 'dated',
      name: 'Dated',
      targetCentavos: 10000,
      createdAt: now,
      targetDate: DateTime(2026, 12, 22),
    );
    final suggestion = calculateGoalSavingsSuggestion(
      goal: goal,
      savedCentavos: 2500,
      now: now,
    );
    expect(suggestion.daysRemaining, 10);
    expect(suggestion.dailyCentavos, 750);
    expect(suggestion.weeklyCentavos, 5250);

    final noDeadline = calculateGoalSavingsSuggestion(
      goal: _goal('undated', 'Undated', 10000),
      savedCentavos: 2500,
      now: now,
    );
    expect(noDeadline.hasDeadline, isFalse);
    expect(noDeadline.dailyCentavos, isNull);

    final expiredGoal = goal.copyWith(targetDate: DateTime(2026, 12, 12));
    final expired = calculateGoalSavingsSuggestion(
      goal: expiredGoal,
      savedCentavos: 2500,
      now: now,
    );
    expect(expired.isDeadlinePassed, isTrue);
    expect(expired.dailyCentavos, isNull);
  });

  test('round-up uses exact centavos and the next selected increment', () {
    expect(
      calculateRoundUpCentavos(
        expenseCentavos: 1001,
        incrementCentavos: 1000,
      ),
      999,
    );
    expect(
      calculateRoundUpCentavos(
        expenseCentavos: 10000,
        incrementCentavos: 10000,
      ),
      0,
    );
    expect(
      calculateRoundUpCentavos(
        expenseCentavos: 12050,
        incrementCentavos: 10000,
      ),
      7950,
    );
    expect(
      () => calculateRoundUpCentavos(
        expenseCentavos: 10,
        incrementCentavos: 999,
      ),
      throwsArgumentError,
    );
  });

  test('charts use external history and exclude internal allocation movements', () {
    final now = DateTime(2026, 12, 13, 17);
    final goal = _goal('chart-goal', 'Chart goal', 5000);
    final records = AccountRecords(
      goals: [goal],
      transactions: [
        SavingsTransaction(
          id: 'deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 5000,
          category: 'Allowance',
          date: now,
        ),
        SavingsTransaction(
          id: 'withdrawal',
          kind: TransactionKind.withdrawal,
          amountCentavos: 1000,
          category: 'Purchase',
          date: now,
        ),
      ],
      allocationMovements: [
        GoalAllocationMovement(
          id: 'allocate',
          goalId: goal.id,
          kind: AllocationMovementKind.allocate,
          amountCentavos: 2000,
          date: now,
          source: AllocationMovementSource.manual,
        ),
      ],
    );

    final growth = sevenDaySavingsGrowth(records, now);
    final week = weeklyDepositWithdrawalActivity(records, now);
    final distribution = savingsDistribution(records);

    expect(growth, hasLength(7));
    expect(growth.last.balanceCentavos, 4000);
    expect(week[now.weekday - 1].depositsCentavos, 5000);
    expect(week[now.weekday - 1].withdrawalsCentavos, 1000);
    expect(
      distribution.map((entry) => entry.amountCentavos).toList(),
      [2000, 2000],
    );
    expect(
      distribution.fold(0, (total, entry) => total + entry.amountCentavos),
      records.totalSavingsCentavos,
    );
  });
}

AccountRecords _records({
  required int available,
  required List<SavingsGoal> goals,
  List<SavingsTransaction> goalTransactions = const [],
}) => AccountRecords(
  goals: goals,
  transactions: [
    SavingsTransaction(
      id: 'available-deposit',
      kind: TransactionKind.deposit,
      amountCentavos: available,
      category: 'Allowance',
      date: DateTime(2026, 5, 1),
    ),
    ...goalTransactions,
  ],
);

SavingsGoal _goal(String id, String name, int target) => SavingsGoal(
  id: id,
  name: name,
  targetCentavos: target,
  createdAt: DateTime(2026, 5, 1),
);
