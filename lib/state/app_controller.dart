import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../data/local_account.dart';
import '../data/quest_engine.dart';
import '../data/quest_models.dart';

enum AppPhase { loading, welcome, profileSetup, authenticated }

class AppController extends ChangeNotifier {
  AppController(
    this._repository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LocalAccountRepository _repository;
  final QuestEngine _questEngine = const QuestEngine();
  final DateTime Function() _clock;
  final Random _random = Random.secure();
  AppPhase _phase = AppPhase.loading;
  LocalAccount? _account;
  bool _initialized = false;

  AppPhase get phase => _phase;
  LocalAccount? get account => _account;
  int get totalSavingsCentavos =>
      _account?.records.totalSavingsCentavos ?? 0;
  int get availableSavingsCentavos =>
      _account?.records.availableSavingsCentavos ?? 0;
  int get allocatedSavingsCentavos =>
      _account?.records.allocatedSavingsCentavos ?? 0;
  int get totalXp => _account?.records.xpHistory.fold<int>(
        0,
        (total, entry) => total + (entry['xp'] is int ? entry['xp']! as int : 0),
      ) ??
      0;
  int get currentLevel => totalXp ~/ 100 + 1;
  int get levelProgressXp => totalXp % 100;

  int savedForGoalCentavos(String goalId) =>
      _account?.records.savedForGoalCentavos(goalId) ?? 0;

  Future<void> initialize() async {
    if (_initialized) return;
    final restored = await _repository.restoreSession();
    final account = await _reconcileAccount(restored);
    _account = account;
    _phase = account == null
        ? AppPhase.welcome
        : account.profileSetupComplete
        ? AppPhase.authenticated
        : AppPhase.profileSetup;
    _initialized = true;
    notifyListeners();
  }

  Future<void> register({
    required String displayName,
    required String username,
    required String password,
  }) async {
    _account = await _repository.register(
      displayName: displayName,
      username: username,
      password: password,
    );
    _phase = AppPhase.profileSetup;
    notifyListeners();
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final signedIn = await _repository.login(
      username: username,
      password: password,
    );
    _account = await _reconcileAccount(signedIn);
    _phase = _account!.profileSetupComplete
        ? AppPhase.authenticated
        : AppPhase.profileSetup;
    notifyListeners();
  }

  Future<void> finishProfileSetup({
    required String displayName,
    String? firstGoalName,
    int? firstGoalTargetCentavos,
  }) async {
    final account = _account;
    if (account == null) {
      throw const AccountRepositoryException('No signed-in account was found.');
    }
    _account = await _repository.completeProfileSetup(
      accountId: account.id,
      displayName: displayName,
      firstGoalName: firstGoalName,
      firstGoalTargetCentavos: firstGoalTargetCentavos,
    );
    _phase = AppPhase.authenticated;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String displayName,
    required String username,
  }) async {
    final account = _account;
    if (account == null) {
      throw const AccountRepositoryException('No signed-in account was found.');
    }
    _account = await _repository.updateProfile(
      accountId: account.id,
      displayName: displayName,
      username: username,
    );
    notifyListeners();
  }

  QuestProgress questProgress(QuestId id) {
    final quest = QuestDefinition.forId(id);
    final records = _requireAccount().records;
    final now = _clock();
    final progress = _questEngine.progressFor(quest, records, now);
    if (_questEngine.isCompleted(quest, records, now) &&
        progress.current < progress.target) {
      return QuestProgress(
        current: progress.target,
        target: progress.target,
        unit: progress.unit,
      );
    }
    return progress;
  }

  bool isQuestStarted(QuestId id) => _questEngine.isStarted(
    QuestDefinition.forId(id),
    _requireAccount().records,
    _clock(),
  );

  bool isQuestAbandoned(QuestId id) => _questEngine.isAbandoned(
    QuestDefinition.forId(id),
    _requireAccount().records,
    _clock(),
  );

  bool isQuestCompleted(QuestId id) => _questEngine.isCompleted(
    QuestDefinition.forId(id),
    _requireAccount().records,
    _clock(),
  );

  Future<void> startQuest(QuestId id) async {
    final account = _requireAccount();
    final quest = QuestDefinition.forId(id);
    final records = _questEngine.start(quest, account.records, _clock());
    await _saveRecords(account, records);
  }

  Future<void> abandonQuest(QuestId id) async {
    final account = _requireAccount();
    final quest = QuestDefinition.forId(id);
    final records = _questEngine.abandon(quest, account.records, _clock());
    await _saveRecords(account, records);
  }

  Future<void> visitTransactionHistory() async {
    final account = _requireAccount();
    final records = _questEngine.markHistoryVisited(account.records, _clock());
    if (identical(records, account.records)) return;
    await _saveRecords(account, records);
  }

  void refreshQuestProgress() => notifyListeners();

  Future<void> openDemoAccount() async {
    final demoAccount = await _repository.openDemoAccount();
    final migrated = demoAccount.records.migrateLegacyAllocations(_clock());
    final records = _questEngine.reconcile(migrated, _clock());
    await _repository.saveRecords(accountId: demoAccount.id, records: records);
    _account = demoAccount.copyWith(records: records);
    _phase = AppPhase.authenticated;
    _initialized = true;
    notifyListeners();
  }

  Future<SavingsGoal> createGoal({
    required String name,
    required int targetCentavos,
    DateTime? targetDate,
    String description = '',
  }) async {
    _validateGoal(name, targetCentavos);
    final account = _requireAccount();
    final goal = SavingsGoal(
      id: _newId(),
      name: name.trim(),
      targetCentavos: targetCentavos,
      createdAt: DateTime.now(),
      targetDate: targetDate,
      description: description.trim(),
    );
    final records = account.records.copyWith(
      goals: [...account.records.goals, goal],
    );
    await _saveRecords(account, records, clearFirstGoalDraft: true);
    return goal;
  }

  Future<void> updateGoal({
    required String goalId,
    required String name,
    required int targetCentavos,
    DateTime? targetDate,
    String description = '',
  }) async {
    _validateGoal(name, targetCentavos);
    final account = _requireAccount();
    final goals = account.records.goals.map((goal) {
      if (goal.id != goalId) return goal;
      return goal.copyWith(
        name: name.trim(),
        targetCentavos: targetCentavos,
        targetDate: targetDate,
        description: description.trim(),
        clearTargetDate: targetDate == null,
      );
    }).toList();
    if (!goals.any((goal) => goal.id == goalId)) {
      throw const AccountRepositoryException('Savings goal could not be found.');
    }
    await _saveRecords(account, account.records.copyWith(goals: goals));
  }

  Future<void> setGoalPaused(String goalId, {required bool isPaused}) async {
    final account = _requireAccount();
    var found = false;
    final goals = account.records.goals.map((goal) {
      if (goal.id != goalId) return goal;
      found = true;
      return goal.copyWith(isPaused: isPaused);
    }).toList();
    if (!found) {
      throw const AccountRepositoryException('Savings goal could not be found.');
    }
    await _saveRecords(account, account.records.copyWith(goals: goals));
  }

  Future<void> allocateToGoals(
    Map<String, int> allocations, {
    AllocationMovementSource source = AllocationMovementSource.manual,
  }) async {
    final account = _requireAccount();
    final requested = allocations.entries
        .where((entry) => entry.value > 0)
        .toList();
    if (requested.isEmpty || allocations.values.any((amount) => amount < 0)) {
      throw const AccountRepositoryException(
        'Choose a positive amount to allocate.',
      );
    }
    final totalRequested = requested.fold<BigInt>(
      BigInt.zero,
      (total, entry) => total + BigInt.from(entry.value),
    );
    if (totalRequested > BigInt.from(account.records.availableSavingsCentavos)) {
      throw const AccountRepositoryException(
        'This allocation exceeds available savings.',
      );
    }

    final movements = <GoalAllocationMovement>[];
    for (final entry in requested) {
      final goal = account.records.goals.where((item) => item.id == entry.key);
      if (goal.isEmpty ||
          goal.first.isArchived ||
          goal.first.isPaused ||
          entry.value > goal.first.targetCentavos -
              account.records.savedForGoalCentavos(entry.key)) {
        throw const AccountRepositoryException(
          'Choose active, incomplete goals and stay within each target.',
        );
      }
      if (entry.value > maxSafeCentavos) {
        throw const AccountRepositoryException(
          'The allocation amount is too large to represent safely.',
        );
      }
      movements.add(
        GoalAllocationMovement(
          id: _newId(),
          goalId: entry.key,
          kind: AllocationMovementKind.allocate,
          amountCentavos: entry.value,
          date: _clock(),
          source: source,
        ),
      );
    }
    final records = account.records.copyWith(
      allocationMovements: [
        ...account.records.allocationMovements,
        ...movements,
      ],
    );
    _validateBalances(records);
    await _saveRecords(account, records);
  }

  Future<void> releaseFromGoal({
    required String goalId,
    required int amountCentavos,
  }) async {
    final account = _requireAccount();
    final goals = account.records.goals.where((goal) => goal.id == goalId);
    if (goals.isEmpty || goals.first.isArchived) {
      throw const AccountRepositoryException(
        'Choose an active savings goal.',
      );
    }
    final saved = account.records.savedForGoalCentavos(goalId);
    if (amountCentavos <= 0 ||
        amountCentavos > saved ||
        amountCentavos > maxSafeCentavos) {
      throw const AccountRepositoryException(
        'Enter an amount no greater than the goal allocation.',
      );
    }
    final records = account.records.copyWith(
      allocationMovements: [
        ...account.records.allocationMovements,
        GoalAllocationMovement(
          id: _newId(),
          goalId: goalId,
          kind: AllocationMovementKind.release,
          amountCentavos: amountCentavos,
          date: _clock(),
          source: AllocationMovementSource.manual,
        ),
      ],
    );
    _validateBalances(records);
    await _saveRecords(account, records);
  }

  Future<void> archiveGoal(String goalId) async {
    final account = _requireAccount();
    var found = false;
    final goals = account.records.goals.map((goal) {
      if (goal.id != goalId) return goal;
      found = true;
      return goal.copyWith(isArchived: true, isPaused: false);
    }).toList();
    if (!found) {
      throw const AccountRepositoryException('Savings goal could not be found.');
    }
    final saved = account.records.savedForGoalCentavos(goalId);
    final movements = saved <= 0
        ? account.records.allocationMovements
        : [
            ...account.records.allocationMovements,
            GoalAllocationMovement(
              id: _newId(),
              goalId: goalId,
              kind: AllocationMovementKind.release,
              amountCentavos: saved,
              date: _clock(),
              source: AllocationMovementSource.archive,
            ),
          ];
    final records = account.records.copyWith(
      goals: goals,
      allocationMovements: movements,
    );
    _validateBalances(records);
    await _saveRecords(account, records);
  }

  Future<void> addTransaction({
    required TransactionKind kind,
    required int amountCentavos,
    required String category,
    required DateTime date,
    String? goalId,
    String note = '',
  }) async {
    _validateTransaction(amountCentavos, category);
    final account = _requireAccount();
    _validateGoalAssignment(account.records.goals, goalId);
    final transaction = SavingsTransaction(
      id: _newId(),
      kind: kind,
      amountCentavos: amountCentavos,
      category: category.trim(),
      date: date,
      goalId: goalId,
      note: note.trim(),
    );
    final records = account.records.copyWith(
      transactions: [...account.records.transactions, transaction],
    );
    _validateBalances(records);
    await _saveRecords(account, records);
  }

  Future<void> updateTransaction({
    required String transactionId,
    required TransactionKind kind,
    required int amountCentavos,
    required String category,
    required DateTime date,
    String? goalId,
    String note = '',
  }) async {
    _validateTransaction(amountCentavos, category);
    final account = _requireAccount();
    SavingsTransaction? oldTransaction;
    for (final transaction in account.records.transactions) {
      if (transaction.id == transactionId) {
        oldTransaction = transaction;
        break;
      }
    }
    if (oldTransaction == null) {
      throw const AccountRepositoryException('Transaction could not be found.');
    }
    _validateGoalAssignment(
      account.records.goals,
      goalId,
      allowArchivedGoalId: oldTransaction.goalId,
    );
    final replacement = SavingsTransaction(
      id: transactionId,
      kind: kind,
      amountCentavos: amountCentavos,
      category: category.trim(),
      date: date,
      goalId: goalId,
      note: note.trim(),
    );
    final records = account.records.copyWith(
      transactions: account.records.transactions
          .map((transaction) =>
              transaction.id == transactionId ? replacement : transaction)
          .toList(),
    );
    _validateBalances(records);
    await _saveRecords(account, records);
  }

  Future<void> deleteTransaction(String transactionId) async {
    final account = _requireAccount();
    final transactions = account.records.transactions
        .where((transaction) => transaction.id != transactionId)
        .toList();
    if (transactions.length == account.records.transactions.length) {
      throw const AccountRepositoryException('Transaction could not be found.');
    }
    final records = account.records.copyWith(transactions: transactions);
    _validateBalances(records);
    await _saveRecords(account, records);
  }

  Future<void> logout() async {
    await _repository.logout();
    _account = null;
    _phase = AppPhase.welcome;
    notifyListeners();
  }

  Future<void> _saveRecords(
    LocalAccount account,
    AccountRecords records,
    {bool clearFirstGoalDraft = false}
  ) async {
    final reconciled = _questEngine.reconcile(records, _clock());
    await _repository.saveRecords(
      accountId: account.id,
      records: reconciled,
      clearFirstGoalDraft: clearFirstGoalDraft,
    );
    _account = account.copyWith(
      records: reconciled,
      clearFirstGoalDraft: clearFirstGoalDraft,
    );
    notifyListeners();
  }

  Future<LocalAccount?> _reconcileAccount(LocalAccount? account) async {
    if (account == null) return null;
    final migrated = account.records.migrateLegacyAllocations(_clock());
    final records = _questEngine.reconcile(migrated, _clock());
    if (identical(records, account.records)) return account;
    await _repository.saveRecords(accountId: account.id, records: records);
    return account.copyWith(records: records);
  }

  LocalAccount _requireAccount() {
    final account = _account;
    if (account == null) {
      throw const AccountRepositoryException('No signed-in account was found.');
    }
    return account;
  }

  void _validateGoal(String name, int targetCentavos) {
    if (name.trim().isEmpty) {
      throw const AccountRepositoryException('Enter a name for this goal.');
    }
    if (targetCentavos <= 0) {
      throw const AccountRepositoryException(
        'Enter a target greater than zero.',
      );
    }
    if (targetCentavos > maxSafeCentavos) {
      throw const AccountRepositoryException(
        'The target amount is too large to represent safely.',
      );
    }
  }

  void _validateTransaction(int amountCentavos, String category) {
    if (amountCentavos <= 0) {
      throw const AccountRepositoryException(
        'Enter an amount greater than zero.',
      );
    }
    if (amountCentavos > maxSafeCentavos) {
      throw const AccountRepositoryException(
        'The transaction amount is too large to represent safely.',
      );
    }
    if (category.trim().isEmpty) {
      throw const AccountRepositoryException('Enter a transaction category.');
    }
  }

  void _validateGoalAssignment(
    List<SavingsGoal> goals,
    String? goalId, {
    String? allowArchivedGoalId,
  }) {
    if (goalId == null) return;
    final matches = goals.where((goal) => goal.id == goalId);
    if (matches.isEmpty ||
        (matches.first.isArchived && goalId != allowArchivedGoalId)) {
      throw const AccountRepositoryException(
        'Choose an active savings goal or leave it unassigned.',
      );
    }
  }

  void _validateBalances(AccountRecords records) {
    if (records.totalSavingsCentavos < 0) {
      throw const AccountRepositoryException(
        'This change would make total savings negative.',
      );
    }
    if (records.totalSavingsCentavos > maxSafeCentavos) {
      throw const AccountRepositoryException(
        'This change exceeds the safe savings amount limit.',
      );
    }
    var allocated = BigInt.zero;
    for (final goal in records.goals.where((item) => !item.isArchived)) {
      final saved = records.savedForGoalCentavos(goal.id);
      if (saved < 0) {
        throw AccountRepositoryException(
          'This change would make ${goal.name} savings negative. '
          'Adjust or remove a later withdrawal first.',
        );
      }
      if (saved > maxSafeCentavos) {
        throw AccountRepositoryException(
          '${goal.name} savings exceed the safe amount limit.',
        );
      }
      allocated += BigInt.from(saved);
    }
    if (allocated > BigInt.from(records.totalSavingsCentavos)) {
      throw const AccountRepositoryException(
        'This change would make available savings negative.',
      );
    }
  }

  String _newId() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
