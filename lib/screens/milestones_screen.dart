import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../widgets/financial_widgets.dart';
import '../widgets/smart_savings_widgets.dart';
import 'goal_details_screen.dart';
import 'goal_form_screen.dart';

class MilestonesScreen extends StatefulWidget {
  const MilestonesScreen({super.key});

  @override
  State<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends State<MilestonesScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final allGoals = controller.account!.records.goals;
    final activeGoals = allGoals.where((goal) => !goal.isArchived).toList();
    final visibleGoals = allGoals.where((goal) {
      if (_selectedTab == 2) return goal.isArchived;
      if (goal.isArchived) return false;
      final saved = controller.savedForGoalCentavos(goal.id);
      return _selectedTab == 0
          ? saved < goal.targetCentavos
          : saved >= goal.targetCentavos;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final savedAcrossGoals = activeGoals.fold(
      0,
      (total, goal) => total + controller.savedForGoalCentavos(goal.id),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _GoalTab(
                    label: 'Active',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                  _GoalTab(
                    label: 'Completed',
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                  _GoalTab(
                    label: 'Archived',
                    selected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                ],
              ),
              if (_selectedTab == 0) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Saved across goals',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        formatPhp(savedAcrossGoals),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Available to allocate · ${formatPhp(controller.availableSavingsCentavos)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => showAllocationPlanner(context),
                  icon: const Icon(Icons.tune),
                  label: const Text('Plan allocations'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    backgroundColor: AppColors.paper,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (visibleGoals.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text(
                    _selectedTab == 0
                        ? 'No active goals yet.'
                        : _selectedTab == 1
                        ? 'No completed goals yet.'
                        : 'No archived goals yet.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                )
              else
                ...visibleGoals.map((goal) {
                  final saved = controller.savedForGoalCentavos(goal.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        GoalProgressCard(
                          goal: goal,
                          savedCentavos: saved,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  GoalDetailsScreen(goalId: goal.id),
                            ),
                          ),
                        ),
                        if (!goal.isArchived)
                          GoalSavingsPlan(goal: goal, savedCentavos: saved),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 4),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GoalFormScreen(),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  backgroundColor: AppColors.paper,
                  side: const BorderSide(color: AppColors.border),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('+ New Goal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalTab extends StatelessWidget {
  const _GoalTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.gold : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.goldDark : AppColors.muted,
            fontSize: 13,
          ),
        ),
      ),
    ),
  );
}
