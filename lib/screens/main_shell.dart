import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'milestones_screen.dart';
import 'profile_screen.dart';
import 'quests_screen.dart';
import 'rewards_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const _modules = [
    ('Home', Icons.home_outlined),
    ('Quests', Icons.bookmark_border),
    ('Milestones', Icons.flag_outlined),
    ('Rewards', Icons.card_giftcard_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AppController>().account!;
    final title = _selectedIndex == 0
        ? 'Hi, ${account.displayName}'
        : _modules[_selectedIndex].$1;
    final initial = account.displayName.trim().substring(0, 1).toUpperCase();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    button: true,
                    label: 'Open profile',
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ProfileScreen(),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        key: const Key('profile-avatar'),
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (account.isDemo)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Demo account · sample data only',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  HomeScreen(
                    onOpenQuests: () => _selectTab(1),
                    onOpenMilestones: () => _selectTab(2),
                  ),
                  QuestsScreen(onOpenMilestones: () => _selectTab(2)),
                  const MilestonesScreen(),
                  const RewardsScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _selectTab,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bookmark_border),
              label: 'Quests',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.flag_outlined),
              label: 'Milestones',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.card_giftcard_outlined),
              label: 'Rewards',
            ),
          ],
        ),
      ),
    );
  }

  void _selectTab(int index) => setState(() => _selectedIndex = index);
}
