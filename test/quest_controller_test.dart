import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/financial_models.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/data/quest_models.dart';
import 'package:savequest/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('XP, levels, quest state, and rewards persist per account', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = LocalAccountRepository(
      preferences: preferences,
      passwordHasher: PasswordHasher(iterations: 10000),
    );
    final now = DateTime(2026, 12, 13, 12);
    final controller = AppController(repository, clock: () => now);
    await controller.register(
      displayName: 'First Saver',
      username: 'firstsaver',
      password: 'sample-password',
    );
    await controller.finishProfileSetup(displayName: 'First Saver');

    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 2000,
      category: 'Allowance',
      date: now,
    );
    expect(controller.totalXp, 20);
    await controller.startQuest(QuestId.recordDeposit);
    expect(controller.totalXp, 40);
    await controller.startQuest(QuestId.reviewSpending);
    await controller.visitTransactionHistory();
    expect(controller.totalXp, 160);

    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 8000,
      category: 'Gift',
      date: now,
    );
    expect(controller.totalXp, 260);
    expect(controller.currentLevel, 3);
    expect(controller.levelProgressXp, 60);
    expect(
      controller.account!.records.unlockedAchievementIds,
      contains(AchievementId.questChampion.name),
    );

    await controller.addTransaction(
      kind: TransactionKind.deposit,
      amountCentavos: 100,
      category: 'Allowance',
      date: now,
    );
    expect(controller.totalXp, 260);
    expect(controller.account!.records.xpHistory, hasLength(5));

    await controller.logout();
    await controller.register(
      displayName: 'Second Saver',
      username: 'secondsaver',
      password: 'sample-password',
    );
    await controller.finishProfileSetup(displayName: 'Second Saver');
    expect(controller.totalXp, 0);
    expect(controller.account!.records.transactions, isEmpty);
    expect(controller.account!.records.questStates, isEmpty);

    await controller.logout();
    await controller.login(
      username: 'firstsaver',
      password: 'sample-password',
    );
    expect(controller.totalXp, 260);
    expect(controller.account!.records.xpHistory, hasLength(5));
  });

  test('demo account stays isolated from new accounts', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = LocalAccountRepository(
      preferences: preferences,
      passwordHasher: PasswordHasher(iterations: 10000),
    );
    final controller = AppController(repository);

    await controller.openDemoAccount();
    expect(controller.account!.isDemo, isTrue);
    expect(controller.account!.records.transactions, hasLength(7));
    expect(controller.totalXp, greaterThanOrEqualTo(310));

    await controller.logout();
    await controller.register(
      displayName: 'New Saver',
      username: 'newsaver',
      password: 'sample-password',
    );
    await controller.finishProfileSetup(displayName: 'New Saver');
    expect(controller.account!.isDemo, isFalse);
    expect(controller.account!.records.transactions, isEmpty);
    expect(controller.totalXp, 0);

    await controller.openDemoAccount();
    expect(controller.account!.isDemo, isTrue);
    expect(controller.account!.records.transactions, hasLength(7));
    expect(controller.totalXp, greaterThanOrEqualTo(310));
  });
}
