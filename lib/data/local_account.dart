import 'financial_models.dart';
import 'quest_models.dart';

class AccountRecords {
  const AccountRecords({
    this.transactions = const [],
    this.goals = const [],
    this.xpHistory = const [],
    this.completedQuestPeriods = const [],
    this.questStates = const [],
    this.unlockedAchievementIds = const [],
  });

  final List<SavingsTransaction> transactions;
  final List<SavingsGoal> goals;
  final List<Map<String, Object?>> xpHistory;
  final List<String> completedQuestPeriods;
  final List<QuestPeriodState> questStates;
  final List<String> unlockedAchievementIds;

  int get totalSavingsCentavos => transactions.fold(
    0,
    (total, transaction) => total + transaction.signedAmountCentavos,
  );

  int savedForGoalCentavos(String goalId) => transactions
      .where((transaction) => transaction.goalId == goalId)
      .fold(0, (total, transaction) => total + transaction.signedAmountCentavos);

  AccountRecords copyWith({
    List<SavingsTransaction>? transactions,
    List<SavingsGoal>? goals,
    List<Map<String, Object?>>? xpHistory,
    List<String>? completedQuestPeriods,
    List<QuestPeriodState>? questStates,
    List<String>? unlockedAchievementIds,
  }) => AccountRecords(
    transactions: transactions ?? this.transactions,
    goals: goals ?? this.goals,
    xpHistory: xpHistory ?? this.xpHistory,
    completedQuestPeriods: completedQuestPeriods ?? this.completedQuestPeriods,
    questStates: questStates ?? this.questStates,
    unlockedAchievementIds:
        unlockedAchievementIds ?? this.unlockedAchievementIds,
  );

  Map<String, Object?> toJson() => {
    'transactions': transactions.map((item) => item.toJson()).toList(),
    'goals': goals.map((item) => item.toJson()).toList(),
    'xpHistory': xpHistory,
    'completedQuestPeriods': completedQuestPeriods,
    'questStates': questStates.map((state) => state.toJson()).toList(),
    'unlockedAchievementIds': unlockedAchievementIds,
  };

  factory AccountRecords.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Account records are invalid.');
    }
    return AccountRecords(
      transactions: _readMapList(value['transactions'])
          .map(SavingsTransaction.fromJson)
          .toList(),
      goals: _readMapList(value['goals']).map(SavingsGoal.fromJson).toList(),
      xpHistory: _readMapList(value['xpHistory'] ?? const []),
      completedQuestPeriods: _readStringList(
        value['completedQuestPeriods'] ?? const [],
      ),
      questStates: _readMapList(value['questStates'] ?? const [])
          .map(QuestPeriodState.fromJson)
          .toList(),
      unlockedAchievementIds: _readStringList(
        value['unlockedAchievementIds'] ?? const [],
      ),
    );
  }
}

class LocalAccount {
  const LocalAccount({
    required this.id,
    required this.displayName,
    required this.username,
    required this.passwordSalt,
    required this.passwordHash,
    required this.profileSetupComplete,
    required this.records,
    this.isDemo = false,
    this.firstGoalDraftName,
    this.firstGoalDraftTargetCentavos,
  });

  final String id;
  final String displayName;
  final String username;
  final String passwordSalt;
  final String passwordHash;
  final bool profileSetupComplete;
  final bool isDemo;
  final String? firstGoalDraftName;
  final int? firstGoalDraftTargetCentavos;
  final AccountRecords records;

  Map<String, Object?> toJson() => {
    'id': id,
    'displayName': displayName,
    'username': username,
    'passwordSalt': passwordSalt,
    'passwordHash': passwordHash,
    'profileSetupComplete': profileSetupComplete,
    'isDemo': isDemo,
    'firstGoalDraftName': firstGoalDraftName,
    'firstGoalDraftTargetCentavos': firstGoalDraftTargetCentavos,
    'records': records.toJson(),
  };

  LocalAccount copyWith({
    String? displayName,
    String? username,
    bool? profileSetupComplete,
    bool? isDemo,
    AccountRecords? records,
    String? firstGoalDraftName,
    int? firstGoalDraftTargetCentavos,
    bool clearFirstGoalDraft = false,
  }) => LocalAccount(
    id: id,
    displayName: displayName ?? this.displayName,
    username: username ?? this.username,
    passwordSalt: passwordSalt,
    passwordHash: passwordHash,
    profileSetupComplete: profileSetupComplete ?? this.profileSetupComplete,
    isDemo: isDemo ?? this.isDemo,
    firstGoalDraftName: clearFirstGoalDraft
        ? null
        : firstGoalDraftName ?? this.firstGoalDraftName,
    firstGoalDraftTargetCentavos: clearFirstGoalDraft
        ? null
        : firstGoalDraftTargetCentavos ?? this.firstGoalDraftTargetCentavos,
    records: records ?? this.records,
  );

  factory LocalAccount.fromJson(Map<String, Object?> json) => LocalAccount(
    id: _readString(json, 'id'),
    displayName: _readString(json, 'displayName'),
    username: _readString(json, 'username'),
    passwordSalt: _readString(json, 'passwordSalt'),
    passwordHash: _readString(json, 'passwordHash'),
    profileSetupComplete: _readBool(json, 'profileSetupComplete'),
    isDemo: _readOptionalBool(json, 'isDemo', false),
    firstGoalDraftName: json['firstGoalDraftName'] as String?,
    firstGoalDraftTargetCentavos:
        json['firstGoalDraftTargetCentavos'] as int?,
    records: AccountRecords.fromJson(json['records']),
  );
}

String _readString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Account field "$key" is invalid.');
  }
  return value;
}

bool _readBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Account field "$key" is invalid.');
  }
  return value;
}

bool _readOptionalBool(
  Map<String, Object?> json,
  String key,
  bool defaultValue,
) {
  final value = json[key];
  if (value == null) return defaultValue;
  if (value is! bool) throw FormatException('Account field "$key" is invalid.');
  return value;
}

List<Map<String, Object?>> _readMapList(Object? value) {
  if (value is! List) {
    throw const FormatException('Account record list is invalid.');
  }
  return value.map((item) {
    if (item is! Map<String, dynamic>) {
      throw const FormatException('An account record is invalid.');
    }
    return Map<String, Object?>.from(item);
  }).toList();
}

List<String> _readStringList(Object? value) {
  if (value is! List || value.any((item) => item is! String)) {
    throw const FormatException('Account quest history is invalid.');
  }
  return value.cast<String>();
}
