import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/app.dart';
import 'package:savequest/data/account_repository.dart';
import 'package:savequest/data/password_hasher.dart';
import 'package:savequest/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    controller = AppController(
      LocalAccountRepository(
        preferences: preferences,
        passwordHasher: PasswordHasher(iterations: 10000),
      ),
    );
  });

  testWidgets(
    'registration, module navigation, profile edit, logout and login work',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 895));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(SaveQuestApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Your money goals, made achievable.'), findsOneWidget);
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      final signupFields = find.byType(TextFormField);
      await tester.enterText(signupFields.at(0), 'Jay Santos');
      await tester.enterText(signupFields.at(1), 'jaysaves');
      await tester.enterText(signupFields.at(2), 'sample-password');
      await tester.enterText(signupFields.at(3), 'sample-password');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
      await tester.pumpAndSettle();

      expect(find.text('Profile Setup'), findsOneWidget);
      await tester.tap(find.text('Skip for now'));
      await tester.pumpAndSettle();
      expect(find.text('Hi, Jay Santos'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Quests'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);
      expect(find.text('Milestone'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Milestones'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No active goals yet.'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Rewards'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Total XP earned'), findsOneWidget);
      expect(find.text('Achievements'), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile-avatar')));
      await tester.pumpAndSettle();
      expect(find.text('@jaysaves'), findsOneWidget);
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      final profileFields = find.byType(TextFormField);
      await tester.enterText(profileFields.at(0), 'Jay S.');
      await tester.enterText(profileFields.at(1), 'jayupdated');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(find.text('@jayupdated'), findsOneWidget);

      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(find.text('Your money goals, made achievable.'), findsOneWidget);

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
      final loginFields = find.byType(TextFormField);
      await tester.enterText(loginFields.at(0), 'jayupdated');
      await tester.enterText(loginFields.at(1), 'sample-password');
      await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
      await tester.pumpAndSettle();
      expect(find.text('Hi, Jay S.'), findsOneWidget);
    },
  );

  testWidgets('registration form reports required and invalid values', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 895));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(SaveQuestApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter your name (at least 2 characters).'),
      findsOneWidget,
    );
    expect(
      find.text('Use 3–20 letters, numbers, or underscores.'),
      findsOneWidget,
    );
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
  });

  testWidgets('auth back arrows return to Welcome without changing state', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 895));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(SaveQuestApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your money goals, made achievable.'), findsOneWidget);
    expect(controller.phase, AppPhase.welcome);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your money goals, made achievable.'), findsOneWidget);
    expect(controller.phase, AppPhase.welcome);
  });

  testWidgets('cold startup keeps splash visible for at least 1.2 seconds', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await controller.register(
        displayName: 'Jay Santos',
        username: 'jaysaves',
        password: 'sample-password',
      );
      await controller.finishProfileSetup(displayName: 'Jay Santos');
    });
    await tester.pumpWidget(
      SaveQuestBootstrap(controllerLoader: () async => controller),
    );
    await tester.pump();
    expect(find.text('Small steps, big wins'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1199));
    expect(find.text('Total Savings'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(find.text('Total Savings'), findsOneWidget);
  });
}
