import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/data/financial_models.dart';
import 'package:savequest/data/local_account.dart';
import 'package:savequest/data/quest_engine.dart';
import 'package:savequest/data/quest_models.dart';

void main() {
  const engine = QuestEngine();

  test('daily progress resets at local midnight', () {
    final now = DateTime(2026, 6, 2, 0, 5);
    final yesterday = DateTime(2026, 6, 1, 23, 59);
    final quest = QuestDefinition.forId(QuestId.saveTwentyToday);
    final records = AccountRecords(
      transactions: [
        SavingsTransaction(
          id: 'yesterday',
          kind: TransactionKind.deposit,
          amountCentavos: 5000,
          category: 'Allowance',
          date: yesterday,
        ),
        SavingsTransaction(
          id: 'today',
          kind: TransactionKind.deposit,
          amountCentavos: 1999,
          category: 'Allowance',
          date: DateTime(2026, 6, 2, 0, 1),
        ),
      ],
    );

    final progress = engine.progressFor(quest, records, now);
    expect(progress.current, 1999);
    expect(progress.isComplete, isFalse);
  });

  test('weekly progress starts Monday at local midnight', () {
    final monday = DateTime(2026, 6, 1, 0, 1);
    expect(monday.weekday, DateTime.monday);
    final saveWeekly = QuestDefinition.forId(QuestId.saveHundredThisWeek);
    final sundayRecords = AccountRecords(
      transactions: [
        SavingsTransaction(
          id: 'sunday',
          kind: TransactionKind.deposit,
          amountCentavos: 10000,
          category: 'Allowance',
          date: DateTime(2026, 5, 31, 23, 59),
        ),
      ],
    );
    expect(engine.progressFor(saveWeekly, sundayRecords, monday).current, 0);
  });

  test('started quests award XP once per period', () {
    final now = DateTime(2026, 12, 13, 12);
    final records = AccountRecords(
      transactions: [
        SavingsTransaction(
          id: 'deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 2000,
          category: 'Allowance',
          date: now,
        ),
      ],
    );

    final afterAutomaticQuest = engine.reconcile(records, now);
    expect(afterAutomaticQuest.xpHistory, hasLength(1));
    expect(afterAutomaticQuest.xpHistory.single['xp'], 20);
    expect(
      afterAutomaticQuest.completedQuestPeriods,
      contains('saveTwentyToday@2026-12-13'),
    );

    final started = engine.start(
      QuestDefinition.forId(QuestId.recordDeposit),
      afterAutomaticQuest,
      now,
    );
    final completed = engine.reconcile(started, now);
    expect(completed.xpHistory, hasLength(2));
    expect(
      completed.completedQuestPeriods,
      contains('recordDeposit@2026-12-13'),
    );
    expect(identical(engine.reconcile(completed, now), completed), isTrue);
  });

  test('abandoned active quest can be restarted in its current period', () {
    final now = DateTime(2026, 12, 13, 12);
    final quest = QuestDefinition.forId(QuestId.saveTwentyToday);
    final records = AccountRecords(
      transactions: [
        SavingsTransaction(
          id: 'first-half',
          kind: TransactionKind.deposit,
          amountCentavos: 1000,
          category: 'Allowance',
          date: now,
        ),
      ],
    );
    final abandoned = engine.abandon(quest, records, now);
    expect(engine.isAbandoned(quest, abandoned, now), isTrue);
    expect(engine.reconcile(abandoned, now).xpHistory, isEmpty);

    final restarted = engine.start(quest, abandoned, now);
    final completed = engine.reconcile(
      restarted.copyWith(
        transactions: [
          ...restarted.transactions,
          SavingsTransaction(
            id: 'second-half',
            kind: TransactionKind.deposit,
            amountCentavos: 1000,
            category: 'Gift',
            date: now,
          ),
        ],
      ),
      now,
    );
    expect(engine.isCompleted(quest, completed, now), isTrue);
    expect(completed.xpHistory.single['xp'], 20);
  });

  test(
    'achievements unlock from dated deposits and daily quest completions',
    () {
      final now = DateTime(2026, 12, 13, 12);
      final dailyCompletions = QuestEngine.dailyQuestIds.map(
        (id) => '${id.name}@2026-12-13',
      );
      final records = AccountRecords(
        goals: [
          SavingsGoal(
            id: 'goal',
            name: 'Laptop',
            targetCentavos: 500,
            createdAt: now,
          ),
        ],
        transactions: List.generate(
          7,
          (index) => SavingsTransaction(
            id: 'deposit-$index',
            kind: TransactionKind.deposit,
            amountCentavos: 1000,
            category: 'Allowance',
            date: DateTime(2026, 12, 13 - index, 12),
            goalId: 'goal',
          ),
        ),
        completedQuestPeriods: dailyCompletions.toList(),
      );

      final updated = engine.reconcile(records, now);
      expect(
        updated.unlockedAchievementIds,
        containsAll(AchievementId.values.map((id) => id.name)),
      );
    },
  );

  test('milestone quests use the Emergency Fund match and reference XP', () {
    final now = DateTime(2026, 12, 13, 12);
    final records = AccountRecords(
      goals: [
        SavingsGoal(
          id: 'emergency',
          name: 'eMeRgEnCy FuNd',
          targetCentavos: 200000,
          createdAt: now,
        ),
        SavingsGoal(
          id: 'headphones',
          name: 'Headphones',
          targetCentavos: 30000,
          createdAt: now,
        ),
      ],
      transactions: [
        SavingsTransaction(
          id: 'emergency-deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 100000,
          category: 'Allowance',
          date: now,
          goalId: 'emergency',
        ),
        SavingsTransaction(
          id: 'headphones-deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 22500,
          category: 'Gift',
          date: now,
          goalId: 'headphones',
        ),
      ],
      questStates: [
        for (final id in [
          QuestId.emergencyFundHalf,
          QuestId.goalThreeQuarters,
        ])
          QuestPeriodState(questId: id, periodKey: 'all', startedAt: now),
      ],
    );
    final progress = engine.reconcile(records, now);
    expect(
      progress.xpHistory
          .where((entry) => entry['questId'] == QuestId.emergencyFundHalf.name)
          .single['xp'],
      50,
    );
    expect(
      progress.xpHistory
          .where((entry) => entry['questId'] == QuestId.goalThreeQuarters.name)
          .single['xp'],
      50,
    );

    final completedGoal = progress.copyWith(
      transactions: [
        ...progress.transactions,
        SavingsTransaction(
          id: 'final-deposit',
          kind: TransactionKind.deposit,
          amountCentavos: 7500,
          category: 'Allowance',
          date: now,
          goalId: 'headphones',
        ),
      ],
    );
    final beforeFirstGoalStart = engine.reconcile(completedGoal, now);
    expect(
      beforeFirstGoalStart.xpHistory.where(
        (entry) => entry['questId'] == QuestId.firstCompletedGoal.name,
      ),
      isEmpty,
    );
    final started = engine.start(
      QuestDefinition.forId(QuestId.firstCompletedGoal),
      beforeFirstGoalStart,
      now,
    );
    final finished = engine.reconcile(started, now);
    expect(
      finished.xpHistory
          .where((entry) => entry['questId'] == QuestId.firstCompletedGoal.name)
          .single['xp'],
      150,
    );
  });
}
