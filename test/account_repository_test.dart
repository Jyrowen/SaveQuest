import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late LocalAccountRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    repository = LocalAccountRepository(
      preferences: preferences,
      passwordHasher: PasswordHasher(iterations: 10000),
    );
  });

  test('stores only a salted hash and restores account-specific empty records', () async {
    final account = await repository.register(
      displayName: 'Jay Santos',
      username: 'JaySaves',
      password: 'sample-password',
    );

    expect(account.records.transactions, isEmpty);
    expect(account.records.goals, isEmpty);
    expect(account.records.xpHistory, isEmpty);
    expect(account.username, 'jaysaves');

    final savedJson = preferences.getString(LocalAccountRepository.storageKey)!;
    expect(savedJson, isNot(contains('sample-password')));
    expect(savedJson, contains('passwordSalt'));
    expect(savedJson, contains('passwordHash'));
    expect((await repository.restoreSession())?.id, account.id);
  });

  test('login persists the session and logout clears only the active session', () async {
    final created = await repository.register(
      displayName: 'Jay Santos',
      username: 'jaysaves',
      password: 'sample-password',
    );
    await repository.logout();
    expect(await repository.restoreSession(), isNull);

    final signedIn = await repository.login(
      username: 'JAYSAVES',
      password: 'sample-password',
    );
    expect(signedIn.id, created.id);
    expect((await repository.restoreSession())?.id, created.id);

    await repository.logout();
    expect(await repository.restoreSession(), isNull);
    await expectLater(
      repository.login(username: 'jaysaves', password: 'wrong-password'),
      throwsA(isA<AccountRepositoryException>()),
    );
  });

  test('rejects duplicate usernames and incomplete goal setup', () async {
    await repository.register(
      displayName: 'Jay Santos',
      username: 'jaysaves',
      password: 'sample-password',
    );
    await expectLater(
      repository.register(
        displayName: 'Other User',
        username: 'JAYSAVES',
        password: 'another-password',
      ),
      throwsA(isA<AccountRepositoryException>()),
    );

    final account = (await repository.restoreSession())!;
    await expectLater(
      repository.completeProfileSetup(
        accountId: account.id,
        displayName: account.displayName,
        firstGoalName: 'Laptop',
      ),
      throwsA(isA<AccountRepositoryException>()),
    );
  });

  test('profile setup preserves an integer-centavo goal draft without creating a goal', () async {
    final account = await repository.register(
      displayName: 'Jay Santos',
      username: 'jaysaves',
      password: 'sample-password',
    );

    final updated = await repository.completeProfileSetup(
      accountId: account.id,
      displayName: 'Jay',
      firstGoalName: 'New laptop',
      firstGoalTargetCentavos: 125099,
    );

    expect(updated.profileSetupComplete, isTrue);
    expect(updated.firstGoalDraftTargetCentavos, 125099);
    expect(updated.records.goals, isEmpty);
    expect((await repository.restoreSession())?.firstGoalDraftName, 'New laptop');
  });
}
