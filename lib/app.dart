import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/account_repository.dart';
import 'screens/main_shell.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'state/app_controller.dart';
import 'theme/app_theme.dart';

class SaveQuestApp extends StatelessWidget {
  const SaveQuestApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: controller,
    child: MaterialApp(
      title: 'SaveQuest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _AppStartGate(),
    ),
  );
}

class SaveQuestBootstrap extends StatefulWidget {
  const SaveQuestBootstrap({
    super.key,
    this.controllerLoader = createAppController,
    this.minimumSplashDuration = const Duration(milliseconds: 1200),
  });

  final Future<AppController> Function() controllerLoader;
  final Duration minimumSplashDuration;

  @override
  State<SaveQuestBootstrap> createState() => _SaveQuestBootstrapState();
}

class _SaveQuestBootstrapState extends State<SaveQuestBootstrap> {
  late final Future<AppController> _startup = _load();

  Future<AppController> _load() async {
    final minimumDuration = Future<void>.delayed(widget.minimumSplashDuration);
    final controller = await widget.controllerLoader();
    await Future.wait<void>([controller.initialize(), minimumDuration]);
    return controller;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppController>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return MaterialApp(
          title: 'SaveQuest',
          theme: AppTheme.light,
          home: Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'SaveQuest could not load your local account data.\n'
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return MaterialApp(
          title: 'SaveQuest',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const SplashScreen(),
        );
      }
      return SaveQuestApp(controller: snapshot.data!);
    },
  );
}

class _AppStartGate extends StatefulWidget {
  const _AppStartGate();

  @override
  State<_AppStartGate> createState() => _AppStartGateState();
}

class _AppStartGateState extends State<_AppStartGate> {
  late final Future<void> _startup;

  @override
  void initState() {
    super.initState();
    _startup = context.read<AppController>().initialize();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'SaveQuest could not load your local account data.\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return const SplashScreen();
      }
      return Consumer<AppController>(
        builder: (context, app, _) => switch (app.phase) {
          AppPhase.loading => const SplashScreen(),
          AppPhase.welcome => const WelcomeScreen(),
          AppPhase.profileSetup => const ProfileSetupScreen(),
          AppPhase.authenticated => const MainShell(),
        },
      );
    },
  );
}

Future<AppController> createAppController() async {
  final preferences = await SharedPreferences.getInstance();
  return AppController(
    LocalAccountRepository(preferences: preferences),
  );
}
