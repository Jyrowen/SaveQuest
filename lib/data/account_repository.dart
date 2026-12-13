import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'financial_models.dart';
import 'local_account.dart';
import 'password_hasher.dart';
import 'quest_models.dart';

class AccountRepositoryException implements Exception {
  const AccountRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LocalAccountRepository {
  LocalAccountRepository({
    required this.preferences,
    PasswordHasher? passwordHasher,
  }) : _passwordHasher = passwordHasher ?? PasswordHasher();

  static const storageKey = 'savequest.local_data.v1';
  final SharedPreferences preferences;
  final PasswordHasher _passwordHasher;
  final Random _random = Random.secure();

  Future<LocalAccount?> restoreSession() async {
    final root = _readRoot();
    final userId = root['sessionUserId'];
    if (userId == null) return null;
    if (userId is! String) {
      throw const FormatException('Saved login session is invalid.');
    }
    final accountJson = _accounts(root)[userId];
    if (accountJson == null) {
      throw const FormatException('Saved login account is missing.');
    }
    return LocalAccount.fromJson(_asObjectMap(accountJson));
  }

  Future<LocalAccount> register({
    required String displayName,
    required String username,
    required String password,
  }) async {
    _validateDisplayName(displayName);
    final normalizedUsername = _validateUsername(username);
    _validatePassword(password);

    final root = _readRoot();
    final accounts = _accounts(root);
    final usernameTaken = accounts.values.any((value) {
      final account = LocalAccount.fromJson(_asObjectMap(value));
      return account.username.toLowerCase() == normalizedUsername;
    });
    if (usernameTaken) {
      throw const AccountRepositoryException(
        'That username is already in use.',
      );
    }

    final digest = await _passwordHasher.hash(password);
    final account = LocalAccount(
      id: _newId(),
      displayName: displayName.trim(),
      username: normalizedUsername,
      passwordSalt: digest.salt,
      passwordHash: digest.hash,
      profileSetupComplete: false,
      records: const AccountRecords(),
    );
    accounts[account.id] = account.toJson();
    root['accounts'] = accounts;
    root['sessionUserId'] = account.id;
    await _writeRoot(root);
    return account;
  }

  Future<LocalAccount> openDemoAccount() async {
    final root = _readRoot();
    final accounts = _accounts(root);
    final existingId = root['demoAccountId'];
    if (existingId != null) {
      if (existingId is! String || accounts[existingId] == null) {
        throw const FormatException('Saved demo account is invalid.');
      }
      final existing = LocalAccount.fromJson(
        _asObjectMap(accounts[existingId]),
      );
      if (!existing.isDemo) {
        throw const FormatException('Saved demo account is invalid.');
      }
      root['sessionUserId'] = existing.id;
      await _writeRoot(root);
      return existing;
    }

    final passwordDigest = await _passwordHasher.hash('${_newId()}${_newId()}');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 12);
    const emergencyFundId = 'demo-emergency-fund';
    const headphonesId = 'demo-headphones';
    final goals = [
      SavingsGoal(
        id: emergencyFundId,
        name: 'Emergency Fund',
        targetCentavos: 200000,
        createdAt: today.subtract(const Duration(days: 30)),
        description: 'A cushion for unexpected costs.',
      ),
      SavingsGoal(
        id: headphonesId,
        name: 'New Headphones',
        targetCentavos: 50000,
        createdAt: today.subtract(const Duration(days: 21)),
        description: 'Save a little at a time.',
      ),
    ];
    final transactions = List.generate(7, (index) {
      final isEmergencyFundDeposit = index.isEven;
      return SavingsTransaction(
        id: 'demo-deposit-$index',
        kind: TransactionKind.deposit,
        amountCentavos: isEmergencyFundDeposit ? 25000 : 20000,
        category: isEmergencyFundDeposit ? 'Weekly savings' : 'Allowance',
        date: today.subtract(Duration(days: index)),
        goalId: isEmergencyFundDeposit ? emergencyFundId : headphonesId,
        note: 'Demo activity',
      );
    });
    final dayKey =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    final weeklyStart = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );
    final weekKey =
        '${weeklyStart.year.toString().padLeft(4, '0')}-'
        '${weeklyStart.month.toString().padLeft(2, '0')}-'
        '${weeklyStart.day.toString().padLeft(2, '0')}';
    final records = AccountRecords(
      transactions: transactions,
      goals: goals,
      questStates: [
        QuestPeriodState(
          questId: QuestId.recordDeposit,
          periodKey: dayKey,
          startedAt: now,
        ),
        QuestPeriodState(
          questId: QuestId.reviewSpending,
          periodKey: dayKey,
          startedAt: now,
          historyVisited: true,
        ),
        for (final id in [
          QuestId.emergencyFundHalf,
          QuestId.goalThreeQuarters,
          QuestId.firstCompletedGoal,
        ])
          QuestPeriodState(
            questId: id,
            periodKey: 'all',
            startedAt: now,
          ),
        QuestPeriodState(
          questId: QuestId.saveHundredThisWeek,
          periodKey: weekKey,
          startedAt: now,
        ),
      ],
    );
    final account = LocalAccount(
      id: _newId(),
      displayName: 'Demo Saver',
      username: 'savequest_demo',
      passwordSalt: passwordDigest.salt,
      passwordHash: passwordDigest.hash,
      profileSetupComplete: true,
      isDemo: true,
      records: records,
    );
    accounts[account.id] = account.toJson();
    root['accounts'] = accounts;
    root['demoAccountId'] = account.id;
    root['sessionUserId'] = account.id;
    await _writeRoot(root);
    return account;
  }

  Future<LocalAccount> login({
    required String username,
    required String password,
  }) async {
    if (username.trim().isEmpty || password.isEmpty) {
      throw const AccountRepositoryException(
        'Enter your username and password.',
      );
    }

    final root = _readRoot();
    LocalAccount? matchedAccount;
    for (final value in _accounts(root).values) {
      final account = LocalAccount.fromJson(_asObjectMap(value));
      if (account.username.toLowerCase() == username.trim().toLowerCase()) {
        matchedAccount = account;
        break;
      }
    }
    if (matchedAccount == null) {
      throw const AccountRepositoryException(
        'Username or password is incorrect.',
      );
    }

    final account = matchedAccount;
    final passwordMatches = await _passwordHasher.verify(
      password: password,
      salt: account.passwordSalt,
      expectedHash: account.passwordHash,
    );
    if (!passwordMatches) {
      throw const AccountRepositoryException(
        'Username or password is incorrect.',
      );
    }

    root['sessionUserId'] = account.id;
    await _writeRoot(root);
    return account;
  }

  Future<LocalAccount> completeProfileSetup({
    required String accountId,
    required String displayName,
    String? firstGoalName,
    int? firstGoalTargetCentavos,
  }) async {
    _validateDisplayName(displayName);
    if ((firstGoalName == null) != (firstGoalTargetCentavos == null)) {
      throw const AccountRepositoryException(
        'Enter both a first goal name and target, or leave both blank.',
      );
    }
    if (firstGoalName != null &&
        (firstGoalName.trim().isEmpty || firstGoalTargetCentavos! <= 0)) {
      throw const AccountRepositoryException(
        'Enter a goal name and a target greater than zero.',
      );
    }
    if (firstGoalTargetCentavos != null &&
        firstGoalTargetCentavos > maxSafeCentavos) {
      throw const AccountRepositoryException(
        'The target amount is too large to represent safely.',
      );
    }

    final root = _readRoot();
    final account = _findAccount(root, accountId).copyWith(
      displayName: displayName.trim(),
      profileSetupComplete: true,
      firstGoalDraftName: firstGoalName?.trim(),
      firstGoalDraftTargetCentavos: firstGoalTargetCentavos,
      clearFirstGoalDraft: firstGoalName == null,
    );
    await _saveAccount(root, account);
    return account;
  }

  Future<LocalAccount> updateProfile({
    required String accountId,
    required String displayName,
    required String username,
  }) async {
    _validateDisplayName(displayName);
    final normalizedUsername = _validateUsername(username);
    final root = _readRoot();
    final accounts = _accounts(root);
    final duplicate = accounts.entries.any((entry) {
      if (entry.key == accountId) return false;
      final other = LocalAccount.fromJson(_asObjectMap(entry.value));
      return other.username.toLowerCase() == normalizedUsername;
    });
    if (duplicate) {
      throw const AccountRepositoryException(
        'That username is already in use.',
      );
    }

    final account = _findAccount(
      root,
      accountId,
    ).copyWith(displayName: displayName.trim(), username: normalizedUsername);
    await _saveAccount(root, account);
    return account;
  }

  Future<void> saveRecords({
    required String accountId,
    required AccountRecords records,
    bool clearFirstGoalDraft = false,
  }) async {
    final root = _readRoot();
    final account = _findAccount(
      root,
      accountId,
    ).copyWith(records: records, clearFirstGoalDraft: clearFirstGoalDraft);
    await _saveAccount(root, account);
  }

  Future<void> logout() async {
    final root = _readRoot();
    root['sessionUserId'] = null;
    await _writeRoot(root);
  }

  Future<void> _saveAccount(
    Map<String, Object?> root,
    LocalAccount account,
  ) async {
    final accounts = _accounts(root);
    accounts[account.id] = account.toJson();
    root['accounts'] = accounts;
    await _writeRoot(root);
  }

  LocalAccount _findAccount(Map<String, Object?> root, String accountId) {
    final value = _accounts(root)[accountId];
    if (value == null) {
      throw const AccountRepositoryException('Account could not be found.');
    }
    return LocalAccount.fromJson(_asObjectMap(value));
  }

  Map<String, Object?> _readRoot() {
    final encoded = preferences.getString(storageKey);
    if (encoded == null) {
      return {
        'version': 1,
        'accounts': <String, Object?>{},
        'sessionUserId': null,
      };
    }
    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException(
        'Saved SaveQuest data has an unsupported format.',
      );
    }
    return Map<String, Object?>.from(decoded);
  }

  Map<String, Object?> _accounts(Map<String, Object?> root) {
    final value = root['accounts'];
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Saved account collection is invalid.');
    }
    return Map<String, Object?>.from(value);
  }

  Future<void> _writeRoot(Map<String, Object?> root) async {
    final saved = await preferences.setString(storageKey, jsonEncode(root));
    if (!saved) {
      throw const AccountRepositoryException(
        'SaveQuest could not save local account data.',
      );
    }
  }

  Map<String, Object?> _asObjectMap(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Saved account data is invalid.');
    }
    return Map<String, Object?>.from(value);
  }

  String _newId() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  void _validateDisplayName(String displayName) {
    if (displayName.trim().length < 2) {
      throw const AccountRepositoryException(
        'Enter a name with at least 2 characters.',
      );
    }
  }

  String _validateUsername(String username) {
    final normalized = username.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(normalized)) {
      throw const AccountRepositoryException(
        'Use 3–20 letters, numbers, or underscores for your username.',
      );
    }
    if (normalized == 'savequest_demo') {
      throw const AccountRepositoryException(
        'That username is reserved for the demo account.',
      );
    }
    return normalized;
  }

  void _validatePassword(String password) {
    if (password.length < 8) {
      throw const AccountRepositoryException(
        'Use a password with at least 8 characters.',
      );
    }
  }
}
