import 'financial_models.dart';
import 'local_account.dart';
import 'quest_models.dart';

class QuestEngine {
  const QuestEngine();

  static const dailyQuestIds = {
    QuestId.saveTwentyToday,
    QuestId.recordDeposit,
    QuestId.reviewSpending,
  };

  String periodKey(QuestDefinition quest, DateTime date) {
    final local = date.toLocal();
    return switch (quest.cadence) {
      QuestCadence.daily => _dayKey(local),
      QuestCadence.weekly => _dayKey(_weekStart(local)),
      QuestCadence.milestone => 'all',
    };
  }

  String completionKey(QuestDefinition quest, DateTime date) =>
      '${quest.key}@${periodKey(quest, date)}';

  QuestProgress progressFor(
    QuestDefinition quest,
    AccountRecords records,
    DateTime now,
  ) {
    final localNow = now.toLocal();
    final transactions = records.transactions.where(
      (transaction) =>
          transaction.kind == TransactionKind.deposit &&
          !transaction.date.toLocal().isAfter(localNow),
    );

    switch (quest.id) {
      case QuestId.saveTwentyToday:
        final total = _sumCapped(
          transactions.where((transaction) => _sameDay(transaction.date, localNow)),
          2000,
        );
        return QuestProgress(
          current: total,
          target: 2000,
          unit: QuestProgressUnit.centavos,
        );
      case QuestId.recordDeposit:
        final count = transactions
            .where((transaction) => _sameDay(transaction.date, localNow))
            .length;
        return QuestProgress(
          current: count.clamp(0, 1),
          target: 1,
          unit: QuestProgressUnit.deposits,
        );
      case QuestId.reviewSpending:
        final state = stateFor(quest, records, localNow);
        return QuestProgress(
          current: state?.historyVisited == true ? 1 : 0,
          target: 1,
          unit: QuestProgressUnit.reviews,
        );
      case QuestId.saveHundredThisWeek:
        final weekStart = _weekStart(localNow);
        final total = _sumCapped(
          transactions.where(
            (transaction) => _inRange(transaction.date, weekStart, localNow),
          ),
          10000,
        );
        return QuestProgress(
          current: total,
          target: 10000,
          unit: QuestProgressUnit.centavos,
        );
      case QuestId.depositThreeDays:
        final weekStart = _weekStart(localNow);
        final days = transactions
            .where((transaction) => _inRange(transaction.date, weekStart, localNow))
            .map((transaction) => _dayKey(transaction.date.toLocal()))
            .toSet()
            .length;
        return QuestProgress(
          current: days.clamp(0, 3),
          target: 3,
          unit: QuestProgressUnit.days,
        );
      case QuestId.completeThreeDaily:
        final weekStart = _weekStart(localNow);
        final completions = records.completedQuestPeriods
            .where((key) => _isDailyCompletionInWeek(key, weekStart, localNow))
            .length;
        return QuestProgress(
          current: completions.clamp(0, 3),
          target: 3,
          unit: QuestProgressUnit.challenges,
        );
      case QuestId.emergencyFundHalf:
        final goal = _emergencyFund(records.goals);
        final percent = goal == null
            ? 0
            : _goalPercent(records.savedForGoalCentavos(goal.id), goal.targetCentavos);
        return QuestProgress(
          current: percent,
          target: 50,
          unit: QuestProgressUnit.percent,
        );
      case QuestId.goalThreeQuarters:
        final best = records.goals
            .where((goal) => !goal.isArchived)
            .map((goal) => _goalPercent(
                  records.savedForGoalCentavos(goal.id),
                  goal.targetCentavos,
                ))
            .fold(0, (highest, percent) => percent > highest ? percent : highest);
        return QuestProgress(
          current: best,
          target: 75,
          unit: QuestProgressUnit.percent,
        );
      case QuestId.firstCompletedGoal:
        final completed = records.goals.any(
          (goal) =>
              records.savedForGoalCentavos(goal.id) >= goal.targetCentavos,
        );
        return QuestProgress(
          current: completed ? 1 : 0,
          target: 1,
          unit: QuestProgressUnit.goals,
        );
    }
  }

  bool isCompleted(
    QuestDefinition quest,
    AccountRecords records,
    DateTime now,
  ) => records.completedQuestPeriods.contains(completionKey(quest, now));

  bool isAbandoned(
    QuestDefinition quest,
    AccountRecords records,
    DateTime now,
  ) {
    final state = stateFor(quest, records, now);
    return state?.abandonedAt != null;
  }

  bool isStarted(
    QuestDefinition quest,
    AccountRecords records,
    DateTime now,
  ) {
    if (isCompleted(quest, records, now)) return true;
    if (isAbandoned(quest, records, now)) return false;
    if (quest.startsAutomatically) return true;
    return stateFor(quest, records, now)?.isStarted == true;
  }

  QuestPeriodState? stateFor(
    QuestDefinition quest,
    AccountRecords records,
    DateTime now,
  ) {
    final period = periodKey(quest, now);
    for (final state in records.questStates) {
      if (state.questId == quest.id && state.periodKey == period) return state;
    }
    return null;
  }

  AccountRecords start(
    QuestDefinition quest,
    AccountRecords records,
    DateTime now,
  ) {
    if (isCompleted(quest, records, now)) return records;
    final key = periodKey(quest, now);
    final existing = stateFor(quest, records, now);
    final replacement = QuestPeriodState(
      questId: quest.id,
      periodKey: key,
      startedAt: now,
      historyVisited: false,
    );
    final states = [...records.questStates];
    if (existing == null) {
      states.add(replacement);
    } else {
      final index = states.indexOf(existing);
      states[index] = replacement;
    }
    return records.copyWith(questStates: states);
  }

  AccountRecords abandon(
    QuestDefinition quest,
    AccountRecords records,
    DateTime now,
  ) {
    if (isCompleted(quest, records, now)) return records;
    final key = periodKey(quest, now);
    final existing = stateFor(quest, records, now);
    final replacement = QuestPeriodState(
      questId: quest.id,
      periodKey: key,
      startedAt: existing?.startedAt,
      abandonedAt: now,
      historyVisited: existing?.historyVisited ?? false,
    );
    final states = [...records.questStates];
    if (existing == null) {
      states.add(replacement);
    } else {
      states[states.indexOf(existing)] = replacement;
    }
    return records.copyWith(questStates: states);
  }

  AccountRecords markHistoryVisited(AccountRecords records, DateTime now) {
    final quest = QuestDefinition.forId(QuestId.reviewSpending);
    final state = stateFor(quest, records, now);
    if (state == null || !state.isStarted || state.historyVisited) return records;
    final states = [...records.questStates];
    states[states.indexOf(state)] = state.copyWith(historyVisited: true);
    return records.copyWith(questStates: states);
  }

  AccountRecords reconcile(AccountRecords records, DateTime now) {
    var updated = records;
    for (final quest in QuestDefinition.all) {
      if (isCompleted(quest, updated, now) || !isStarted(quest, updated, now)) {
        continue;
      }
      if (!progressFor(quest, updated, now).isComplete) continue;
      final key = completionKey(quest, now);
      updated = updated.copyWith(
        completedQuestPeriods: [...updated.completedQuestPeriods, key],
        xpHistory: [
          ...updated.xpHistory,
          {
        'questId': quest.key,
        'periodKey': periodKey(quest, now),
        'description': quest.title,
        'xp': quest.rewardXp,
        'earnedAt': now.toIso8601String(),
          },
        ],
      );
    }
    final unlocked = _unlockedAchievements(updated, now);
    final allUnlocked = {...records.unlockedAchievementIds, ...unlocked};
    if (identical(updated, records) &&
        allUnlocked.length == records.unlockedAchievementIds.length) {
      return records;
    }
    return updated.copyWith(unlockedAchievementIds: allUnlocked.toList());
  }

  Set<String> _unlockedAchievements(AccountRecords records, DateTime now) {
    final unlocked = <String>{};
    final deposits = records.transactions
        .where(
          (transaction) =>
              transaction.kind == TransactionKind.deposit &&
              !transaction.date.toLocal().isAfter(now.toLocal()),
        )
        .toList();
    if (deposits.isNotEmpty) {
      unlocked.add(AchievementId.firstDeposit.name);
    }
    final depositDays = deposits
        .map((transaction) => _dayKey(transaction.date.toLocal()))
        .toSet();
    if (depositDays.length >= 3) {
      unlocked.add(AchievementId.consistency.name);
    }
    if (records.goals.any(
      (goal) => records.savedForGoalCentavos(goal.id) >= goal.targetCentavos,
    )) {
      unlocked.add(AchievementId.goalGetter.name);
    }
    final completedDailyCount = records.completedQuestPeriods
        .where(_isDailyCompletion)
        .length;
    if (completedDailyCount >= 3) {
      unlocked.add(AchievementId.questChampion.name);
    }
    if (_hasSevenConsecutiveDays(depositDays)) {
      unlocked.add(AchievementId.streakKeeper.name);
    }
    return unlocked;
  }

  bool _isDailyCompletion(String key) {
    final separator = key.indexOf('@');
    if (separator <= 0) return false;
    final id = QuestId.values.where(
      (item) => item.name == key.substring(0, separator),
    );
    return id.isNotEmpty && dailyQuestIds.contains(id.first);
  }

  bool _isDailyCompletionInWeek(String key, DateTime weekStart, DateTime now) {
    final separator = key.indexOf('@');
    if (separator <= 0) return false;
    final id = QuestId.values.where((item) => item.name == key.substring(0, separator));
    if (id.isEmpty || !dailyQuestIds.contains(id.first)) return false;
    final date = DateTime.tryParse(key.substring(separator + 1));
    if (date == null) return false;
    return !date.isBefore(weekStart) && !date.isAfter(now);
  }

  int _sumCapped(
    Iterable<SavingsTransaction> transactions,
    int target,
  ) {
    var sum = 0;
    for (final transaction in transactions) {
      if (transaction.amountCentavos >= target - sum) return target;
      sum += transaction.amountCentavos;
    }
    return sum;
  }

  SavingsGoal? _emergencyFund(List<SavingsGoal> goals) {
    for (final goal in goals) {
      if (!goal.isArchived && goal.name.trim().toLowerCase() == 'emergency fund') {
        return goal;
      }
    }
    return null;
  }

  int _goalPercent(int saved, int target) {
    if (target <= 0) return 0;
    final percent = BigInt.from(saved) * BigInt.from(100) ~/ BigInt.from(target);
    return percent.toInt().clamp(0, 100);
  }

  bool _hasSevenConsecutiveDays(Set<String> days) {
    final dates = days.map(DateTime.parse).toList()..sort();
    var consecutive = 0;
    DateTime? previous;
    for (final date in dates) {
      consecutive = previous != null && date.difference(previous).inDays == 1
          ? consecutive + 1
          : 1;
      if (consecutive >= 7) return true;
      previous = date;
    }
    return false;
  }

  bool _inRange(DateTime date, DateTime start, DateTime end) {
    final local = date.toLocal();
    return !local.isBefore(start) && !local.isAfter(end);
  }

  bool _sameDay(DateTime first, DateTime second) {
    final a = first.toLocal();
    final b = second.toLocal();
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  DateTime _weekStart(DateTime date) {
    final local = date.toLocal();
    final midnight = DateTime(local.year, local.month, local.day);
    return midnight.subtract(Duration(days: midnight.weekday - DateTime.monday));
  }

  String _dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
