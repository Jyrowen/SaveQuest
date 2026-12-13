import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:savequest/app.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/data/quest_models.dart';
import 'package:savequest/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('quest details start quests and history completes reviews', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 895));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(
      LocalAccountRepository(
        preferences: preferences,
        passwordHasher: PasswordHasher(iterations: 10000),
      ),
    );
    await tester.runAsync(() async {
      await controller.register(
        displayName: 'Quest Saver',
        username: 'questsaver',
        password: 'sample-password',
      );
      await controller.finishProfileSetup(displayName: 'Quest Saver');
    });
    await tester.pumpWidget(SaveQuestApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Quests'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record a savings deposit'));
    await tester.pumpAndSettle();
    expect(find.text('Requirement'), findsOneWidget);
    await tester.tap(find.text('Start Quest'));
    await tester.pumpAndSettle();
    expect(controller.isQuestStarted(QuestId.recordDeposit), isTrue);

    await tester.tap(find.text('Review personal spending'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review history'));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsOneWidget);
    expect(controller.totalXp, 20);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Rewards'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('20 XP'), findsOneWidget);
    await tester.tap(find.text('First Deposit'));
    await tester.pumpAndSettle();
    expect(find.text('LOCKED'), findsOneWidget);
    expect(find.text('Make your first savings deposit.'), findsOneWidget);
  });
}
