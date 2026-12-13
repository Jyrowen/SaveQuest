import 'financial_models.dart';
import 'local_account.dart';

enum AllocationPresetType { balanced, goalFocused, flexible, custom }

class AllocationPercentages {
  const AllocationPercentages({
    required this.priority,
    required this.secondary,
  });

  final int priority;
  final int secondary;

  int get available => 100 - priority - secondary;

  bool get isValid =>
      priority >= 0 &&
      secondary >= 0 &&
      priority <= 100 &&
      secondary <= 100 &&
      priority + secondary <= 100;

  static AllocationPercentages forPreset(AllocationPresetType preset) =>
      switch (preset) {
        AllocationPresetType.balanced =>
          const AllocationPercentages(priority: 50, secondary: 30),
        AllocationPresetType.goalFocused =>
          const AllocationPercentages(priority: 70, secondary: 20),
        AllocationPresetType.flexible =>
          const AllocationPercentages(priority: 30, secondary: 20),
        AllocationPresetType.custom =>
          const AllocationPercentages(priority: 50, secondary: 30),
      };
}

class GoalAllocationPreview {
  const GoalAllocationPreview({
    required this.availableBeforeCentavos,
    required this.allocations,
    required this.availableAfterCentavos,
  });

  final int availableBeforeCentavos;
  final Map<String, int> allocations;
  final int availableAfterCentavos;

  int get totalAllocatedCentavos =>
      allocations.values.fold(0, (total, amount) => total + amount);
}

GoalAllocationPreview previewGoalAllocation({
  required AccountRecords records,
  required String? priorityGoalId,
  required String? secondaryGoalId,
  required AllocationPercentages percentages,
}) {
  if (!percentages.isValid) {
    throw ArgumentError('Goal allocation percentages must total at most 100.');
  }
  if (priorityGoalId != null && priorityGoalId == secondaryGoalId) {
    throw ArgumentError('Choose two different goals.');
  }
  final available = records.availableSavingsCentavos;
  if (available < 0) {
    throw StateError('Available savings cannot be negative.');
  }

  final allocations = <String, int>{};
  void addShare(String? goalId, int percent) {
    if (goalId == null || percent == 0) return;
    final matches = records.goals.where((goal) => goal.id == goalId);
    if (matches.isEmpty) throw ArgumentError('Choose an existing goal.');
    final goal = matches.first;
    final saved = records.savedForGoalCentavos(goal.id);
    if (goal.isArchived || goal.isPaused || saved >= goal.targetCentavos) {
      throw ArgumentError('Choose an active, incomplete goal.');
    }
    final portion = (BigInt.from(available) * BigInt.from(percent) ~/
            BigInt.from(100))
        .toInt();
    final remaining = goal.targetCentavos - saved;
    final amount = portion < remaining ? portion : remaining;
    if (amount > 0) allocations[goal.id] = amount;
  }

  addShare(priorityGoalId, percentages.priority);
  addShare(secondaryGoalId, percentages.secondary);
  final allocated = allocations.values.fold<BigInt>(
    BigInt.zero,
    (total, amount) => total + BigInt.from(amount),
  );
  return GoalAllocationPreview(
    availableBeforeCentavos: available,
    allocations: Map.unmodifiable(allocations),
    availableAfterCentavos: available - allocated.toInt(),
  );
}

class GoalSavingsSuggestion {
  const GoalSavingsSuggestion({
    required this.remainingCentavos,
    required this.daysRemaining,
    required this.dailyCentavos,
    required this.weeklyCentavos,
    required this.isDeadlinePassed,
  });

  final int remainingCentavos;
  final int? daysRemaining;
  final int? dailyCentavos;
  final int? weeklyCentavos;
  final bool isDeadlinePassed;

  bool get isComplete => remainingCentavos == 0;
  bool get hasDeadline => daysRemaining != null;
}

GoalSavingsSuggestion calculateGoalSavingsSuggestion({
  required SavingsGoal goal,
  required int savedCentavos,
  required DateTime now,
}) {
  final remaining = (goal.targetCentavos - savedCentavos).clamp(
    0,
    goal.targetCentavos,
  );
  final targetDate = goal.targetDate;
  if (remaining == 0 || targetDate == null) {
    return GoalSavingsSuggestion(
      remainingCentavos: remaining,
      daysRemaining: null,
      dailyCentavos: null,
      weeklyCentavos: null,
      isDeadlinePassed: false,
    );
  }
  final today = DateTime(now.year, now.month, now.day);
  final targetDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
  if (targetDay.isBefore(today)) {
    return GoalSavingsSuggestion(
      remainingCentavos: remaining,
      daysRemaining: 0,
      dailyCentavos: null,
      weeklyCentavos: null,
      isDeadlinePassed: true,
    );
  }
  final days = targetDay.difference(today).inDays + 1;
  final remainingBig = BigInt.from(remaining);
  final daysBig = BigInt.from(days);
  final daily = _ceilDivide(remainingBig, daysBig).toInt();
  final daysThisWeek = days < 7 ? days : 7;
  final weekly = _ceilDivide(
    remainingBig * BigInt.from(daysThisWeek),
    daysBig,
  ).toInt();
  return GoalSavingsSuggestion(
    remainingCentavos: remaining,
    daysRemaining: days,
    dailyCentavos: daily,
    weeklyCentavos: weekly > remaining ? remaining : weekly,
    isDeadlinePassed: false,
  );
}

BigInt _ceilDivide(BigInt numerator, BigInt denominator) =>
    (numerator + denominator - BigInt.one) ~/ denominator;

const roundUpIncrementsCentavos = [1000, 10000, 100000];

int calculateRoundUpCentavos({
  required int expenseCentavos,
  required int incrementCentavos,
}) {
  if (expenseCentavos <= 0 || expenseCentavos > maxSafeCentavos) {
    throw ArgumentError.value(expenseCentavos, 'expenseCentavos');
  }
  if (!roundUpIncrementsCentavos.contains(incrementCentavos)) {
    throw ArgumentError.value(incrementCentavos, 'incrementCentavos');
  }
  return (incrementCentavos - expenseCentavos % incrementCentavos) %
      incrementCentavos;
}

class SavingsBalancePoint {
  const SavingsBalancePoint({required this.day, required this.balanceCentavos});

  final DateTime day;
  final int balanceCentavos;
}

class WeeklyActivityPoint {
  const WeeklyActivityPoint({
    required this.day,
    required this.depositsCentavos,
    required this.withdrawalsCentavos,
  });

  final DateTime day;
  final int depositsCentavos;
  final int withdrawalsCentavos;
}

class SavingsDistributionEntry {
  const SavingsDistributionEntry({
    required this.label,
    required this.amountCentavos,
  });

  final String label;
  final int amountCentavos;
}

List<SavingsBalancePoint> sevenDaySavingsGrowth(
  AccountRecords records,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  return List.generate(7, (index) {
    final day = today.subtract(Duration(days: 6 - index));
    final endOfDay = day.add(const Duration(days: 1));
    final balance = records.transactions
        .where(
          (transaction) =>
              !transaction.date.toLocal().isAfter(now.toLocal()) &&
              transaction.date.toLocal().isBefore(endOfDay),
        )
        .fold(0, (total, transaction) => total + transaction.signedAmountCentavos);
    return SavingsBalancePoint(day: day, balanceCentavos: balance);
  });
}

List<WeeklyActivityPoint> weeklyDepositWithdrawalActivity(
  AccountRecords records,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: today.weekday - DateTime.monday));
  return List.generate(7, (index) {
    final day = monday.add(Duration(days: index));
    final nextDay = day.add(const Duration(days: 1));
    final transactions = records.transactions.where((transaction) {
      final date = transaction.date.toLocal();
      return !date.isBefore(day) &&
          date.isBefore(nextDay) &&
          !date.isAfter(now.toLocal());
    });
    return WeeklyActivityPoint(
      day: day,
      depositsCentavos: transactions
          .where((transaction) => transaction.kind == TransactionKind.deposit)
          .fold(0, (total, transaction) => total + transaction.amountCentavos),
      withdrawalsCentavos: transactions
          .where((transaction) => transaction.kind == TransactionKind.withdrawal)
          .fold(0, (total, transaction) => total + transaction.amountCentavos),
    );
  });
}

List<SavingsDistributionEntry> savingsDistribution(AccountRecords records) {
  final entries = <SavingsDistributionEntry>[
    SavingsDistributionEntry(
      label: 'Available',
      amountCentavos: records.availableSavingsCentavos,
    ),
    for (final goal in records.goals.where((item) => !item.isArchived))
      if (records.savedForGoalCentavos(goal.id) > 0)
        SavingsDistributionEntry(
          label: goal.name,
          amountCentavos: records.savedForGoalCentavos(goal.id),
        ),
  ];
  return entries;
}
