enum QuestCadence { daily, weekly, milestone }

enum QuestId {
  saveTwentyToday,
  recordDeposit,
  reviewSpending,
  saveHundredThisWeek,
  depositThreeDays,
  completeThreeDaily,
  emergencyFundHalf,
  goalThreeQuarters,
  firstCompletedGoal,
}

enum AchievementId {
  firstDeposit,
  consistency,
  goalGetter,
  questChampion,
  streakKeeper,
}

enum QuestProgressUnit {
  centavos,
  deposits,
  days,
  reviews,
  percent,
  goals,
  challenges,
}

class QuestDefinition {
  const QuestDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.requirement,
    required this.deadline,
    required this.rewardXp,
    required this.cadence,
    required this.progressUnit,
    required this.canAbandon,
    this.startsAutomatically = false,
  });

  final QuestId id;
  final String title;
  final String description;
  final String requirement;
  final String deadline;
  final int rewardXp;
  final QuestCadence cadence;
  final QuestProgressUnit progressUnit;
  final bool canAbandon;
  final bool startsAutomatically;

  String get key => id.name;

  static const all = <QuestDefinition>[
    QuestDefinition(
      id: QuestId.saveTwentyToday,
      title: 'Save at least ₱20 today',
      description: 'Set aside at least ₱20 today to keep your savings habit moving.',
      requirement: 'Save at least ₱20',
      deadline: 'Today',
      rewardXp: 20,
      cadence: QuestCadence.daily,
      progressUnit: QuestProgressUnit.centavos,
      canAbandon: true,
      startsAutomatically: true,
    ),
    QuestDefinition(
      id: QuestId.recordDeposit,
      title: 'Record a savings deposit',
      description: 'Record one deposit today. Every small amount brings your goal closer.',
      requirement: 'Record one deposit',
      deadline: 'Today',
      rewardXp: 20,
      cadence: QuestCadence.daily,
      progressUnit: QuestProgressUnit.deposits,
      canAbandon: false,
    ),
    QuestDefinition(
      id: QuestId.reviewSpending,
      title: 'Review personal spending',
      description: 'Review your transaction history and reflect on your spending today.',
      requirement: 'Review your history',
      deadline: 'Today',
      rewardXp: 20,
      cadence: QuestCadence.daily,
      progressUnit: QuestProgressUnit.reviews,
      canAbandon: false,
    ),
    QuestDefinition(
      id: QuestId.saveHundredThisWeek,
      title: 'Save ₱100 within one week',
      description: 'Build a steady savings habit by setting aside ₱100 within one week.',
      requirement: 'Save ₱100',
      deadline: 'Within one week',
      rewardXp: 100,
      cadence: QuestCadence.weekly,
      progressUnit: QuestProgressUnit.centavos,
      canAbandon: true,
      startsAutomatically: true,
    ),
    QuestDefinition(
      id: QuestId.depositThreeDays,
      title: 'Record savings on three different days',
      description: 'Make a savings deposit on three different days within one week.',
      requirement: 'Save on three days',
      deadline: 'Within one week',
      rewardXp: 100,
      cadence: QuestCadence.weekly,
      progressUnit: QuestProgressUnit.days,
      canAbandon: true,
      startsAutomatically: true,
    ),
    QuestDefinition(
      id: QuestId.completeThreeDaily,
      title: 'Complete three daily challenges',
      description: 'Complete three daily challenges within one week to build momentum.',
      requirement: 'Finish three challenges',
      deadline: 'Within one week',
      rewardXp: 100,
      cadence: QuestCadence.weekly,
      progressUnit: QuestProgressUnit.challenges,
      canAbandon: true,
      startsAutomatically: true,
    ),
    QuestDefinition(
      id: QuestId.emergencyFundHalf,
      title: 'Reach 50% of Emergency Fund',
      description: 'Grow Emergency Fund halfway to its target.',
      requirement: 'Reach 50% of Emergency Fund',
      deadline: 'No deadline',
      rewardXp: 50,
      cadence: QuestCadence.milestone,
      progressUnit: QuestProgressUnit.percent,
      canAbandon: true,
    ),
    QuestDefinition(
      id: QuestId.goalThreeQuarters,
      title: 'Reach 75% of a savings goal',
      description: 'Keep saving toward a goal and reach 75% of its target.',
      requirement: 'Reach 75% of a goal',
      deadline: 'No deadline',
      rewardXp: 50,
      cadence: QuestCadence.milestone,
      progressUnit: QuestProgressUnit.percent,
      canAbandon: true,
    ),
    QuestDefinition(
      id: QuestId.firstCompletedGoal,
      title: 'Complete your first savings goal',
      description: 'Reach the full target amount on one of your savings goals.',
      requirement: 'Complete one goal',
      deadline: 'No deadline',
      rewardXp: 150,
      cadence: QuestCadence.milestone,
      progressUnit: QuestProgressUnit.goals,
      canAbandon: true,
    ),
  ];

  static QuestDefinition forId(QuestId id) =>
      all.firstWhere((definition) => definition.id == id);
}

class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.unlockRequirement,
  });

  final AchievementId id;
  final String title;
  final String description;
  final String unlockRequirement;

  String get key => id.name;

  static const all = <AchievementDefinition>[
    AchievementDefinition(
      id: AchievementId.firstDeposit,
      title: 'First Deposit',
      description: 'You took the first step toward smarter saving.',
      unlockRequirement: 'Make your first savings deposit.',
    ),
    AchievementDefinition(
      id: AchievementId.consistency,
      title: 'Consistency',
      description: 'Build a regular habit, one small deposit at a time.',
      unlockRequirement: 'Record savings on three different days.',
    ),
    AchievementDefinition(
      id: AchievementId.goalGetter,
      title: 'Goal Getter',
      description: 'Turn your savings plan into a completed goal.',
      unlockRequirement: 'Complete your first savings goal.',
    ),
    AchievementDefinition(
      id: AchievementId.questChampion,
      title: 'Quest Champion',
      description: 'Build momentum by completing daily challenges.',
      unlockRequirement: 'Complete three daily challenges.',
    ),
    AchievementDefinition(
      id: AchievementId.streakKeeper,
      title: 'Streak Keeper',
      description: 'Keep the habit going without missing a day.',
      unlockRequirement: 'Record a deposit for seven days in a row.',
    ),
  ];

  static AchievementDefinition forId(AchievementId id) =>
      all.firstWhere((definition) => definition.id == id);
}

class QuestPeriodState {
  const QuestPeriodState({
    required this.questId,
    required this.periodKey,
    this.startedAt,
    this.abandonedAt,
    this.historyVisited = false,
  });

  final QuestId questId;
  final String periodKey;
  final DateTime? startedAt;
  final DateTime? abandonedAt;
  final bool historyVisited;

  bool get isStarted => startedAt != null && abandonedAt == null;

  QuestPeriodState copyWith({
    DateTime? startedAt,
    DateTime? abandonedAt,
    bool clearAbandonedAt = false,
    bool? historyVisited,
  }) => QuestPeriodState(
    questId: questId,
    periodKey: periodKey,
    startedAt: startedAt ?? this.startedAt,
    abandonedAt: clearAbandonedAt ? null : abandonedAt ?? this.abandonedAt,
    historyVisited: historyVisited ?? this.historyVisited,
  );

  Map<String, Object?> toJson() => {
    'questId': questId.name,
    'periodKey': periodKey,
    'startedAt': startedAt?.toIso8601String(),
    'abandonedAt': abandonedAt?.toIso8601String(),
    'historyVisited': historyVisited,
  };

  factory QuestPeriodState.fromJson(Map<String, Object?> json) {
    final id = QuestId.values.where((item) => item.name == json['questId']);
    if (id.isEmpty ||
        json['periodKey'] is! String ||
        (json['startedAt'] != null && json['startedAt'] is! String) ||
        (json['abandonedAt'] != null && json['abandonedAt'] is! String) ||
        (json['historyVisited'] != null && json['historyVisited'] is! bool)) {
      throw const FormatException('A saved quest state is invalid.');
    }
    return QuestPeriodState(
      questId: id.first,
      periodKey: json['periodKey']! as String,
      startedAt: json['startedAt'] == null
          ? null
          : DateTime.parse(json['startedAt']! as String),
      abandonedAt: json['abandonedAt'] == null
          ? null
          : DateTime.parse(json['abandonedAt']! as String),
      historyVisited: json['historyVisited'] as bool? ?? false,
    );
  }
}

class QuestProgress {
  const QuestProgress({
    required this.current,
    required this.target,
    required this.unit,
  });

  final int current;
  final int target;
  final QuestProgressUnit unit;

  double get fraction {
    if (target <= 0) return 0;
    return (current / target).clamp(0, 1);
  }

  bool get isComplete => current >= target;
}
