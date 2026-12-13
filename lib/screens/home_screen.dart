import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/financial_models.dart';
import '../data/quest_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../widgets/app_controls.dart';
import '../widgets/financial_widgets.dart';
import 'goal_form_screen.dart';
import 'goal_details_screen.dart';
import 'history_screen.dart';
import 'transaction_form_screen.dart';
import '../widgets/savings_charts.dart';
import '../widgets/smart_savings_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onOpenQuests, this.onOpenMilestones});

  final VoidCallback? onOpenQuests;
  final VoidCallback? onOpenMilestones;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final account = controller.account!;
    final records = account.records;
    final goals = records.goals.where((goal) => !goal.isArchived).toList();
    final recentTransactions = [...records.transactions]
      ..sort((left, right) => right.date.compareTo(left.date));
    final featuredGoal = goals.isEmpty ? null : goals.first;
    final goalNames = {for (final goal in records.goals) goal.id: goal.name};

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SavingsBalanceSummary(records: records),
              const SizedBox(height: 14),
              SmartSavingsInsights(
                records: records,
                onPlanAllocation: () => showAllocationPlanner(context),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: '+ Add Savings',
                      onPressed: () =>
                          _openTransaction(context, TransactionKind.deposit),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          _openTransaction(context, TransactionKind.withdrawal),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.ink),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Withdraw'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SectionHeading(
                title: 'Savings goal',
                trailing: TextButton(
                  onPressed: featuredGoal == null
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const GoalFormScreen(),
                          ),
                        )
                      : onOpenMilestones,
                  child: Text(featuredGoal == null ? 'Create' : 'View goals'),
                ),
              ),
              const SizedBox(height: 10),
              if (featuredGoal == null)
                _EmptyGoalCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const GoalFormScreen(),
                    ),
                  ),
                )
              else
                GoalProgressCard(
                  goal: featuredGoal,
                  savedCentavos: records.savedForGoalCentavos(featuredGoal.id),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          GoalDetailsScreen(goalId: featuredGoal.id),
                    ),
                  ),
                ),
              const SizedBox(height: 28),
              SectionHeading(
                title: 'Quests',
                trailing: TextButton(
                  onPressed: onOpenQuests,
                  child: const Text('View all'),
                ),
              ),
              const SizedBox(height: 10),
              _HomeQuestCard(
                totalXp: controller.totalXp,
                level: controller.currentLevel,
                progress: controller.questProgress(QuestId.saveTwentyToday),
                onTap: onOpenQuests,
              ),
              const SizedBox(height: 28),
              SectionHeading(
                title: 'Recent transactions',
                trailing: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HistoryScreen(),
                    ),
                  ),
                  child: const Text('View all'),
                ),
              ),
              if (recentTransactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Your savings activity will appear here.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                )
              else
                ...recentTransactions
                    .take(4)
                    .map(
                      (transaction) => Column(
                        children: [
                          TransactionListTile(
                            transaction: transaction,
                            goalName: transaction.goalId == null
                                ? null
                                : goalNames[transaction.goalId],
                            onTap: () =>
                                showTransactionDetails(context, transaction),
                          ),
                          const Divider(height: 1),
                        ],
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  void _openTransaction(BuildContext context, TransactionKind kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransactionFormScreen(initialKind: kind),
      ),
    );
  }
}

class _HomeQuestCard extends StatelessWidget {
  const _HomeQuestCard({
    required this.totalXp,
    required this.level,
    required this.progress,
    required this.onTap,
  });

  final int totalXp;
  final int level;
  final QuestProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.paper,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Save at least ₱20 today',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(
                  'Level $level',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatPhp(progress.current)} / ${formatPhp(progress.target)} · $totalXp XP earned',
              style: const TextStyle(
                color: AppColors.muted,
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.fraction,
                minHeight: 8,
                backgroundColor: AppColors.track,
                color: AppColors.gold,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _EmptyGoalCard extends StatelessWidget {
  const _EmptyGoalCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      alignment: Alignment.centerLeft,
      foregroundColor: AppColors.ink,
      side: const BorderSide(color: AppColors.border),
      padding: const EdgeInsets.all(18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('No savings goals yet'),
        SizedBox(height: 5),
        Text(
          'Create a goal to start tracking your progress.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    ),
  );
}
