import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../widgets/app_controls.dart';
import '../widgets/financial_widgets.dart';
import '../widgets/smart_savings_widgets.dart';
import 'goal_form_screen.dart';
import 'transaction_form_screen.dart';

class GoalDetailsScreen extends StatelessWidget {
  const GoalDetailsScreen({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    SavingsGoal? foundGoal;
    for (final item in controller.account!.records.goals) {
      if (item.id == goalId) {
        foundGoal = item;
        break;
      }
    }
    if (foundGoal == null) {
      return const Scaffold(
        body: Center(child: Text('This savings goal is no longer available.')),
      );
    }
    final goal = foundGoal;

    final saved = controller.savedForGoalCentavos(goal.id);
    final remaining = (goal.targetCentavos - saved).clamp(
      0,
      goal.targetCentavos,
    );
    final transactions =
        controller.account!.records.transactions
            .where((transaction) => transaction.goalId == goal.id)
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final allocationMovements = controller.account!.records.allocationMovements
        .where((movement) => movement.goalId == goal.id)
        .toList();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageTitleBar(
                    title: 'Goal Details',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 16),
                  _GoalSummaryCard(
                    goal: goal,
                    savedCentavos: saved,
                    remainingCentavos: remaining,
                  ),
                  if (goal.isArchived)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: Text(
                        'Archived goal · view-only. Financial history is preserved.',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    )
                  else ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: 'Add Deposit',
                            onPressed: () => _openTransaction(
                              context,
                              goal,
                              TransactionKind.deposit,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _openTransaction(
                              context,
                              goal,
                              TransactionKind.withdrawal,
                            ),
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _GoalActionButton(
                            label: 'Edit',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => GoalFormScreen(goal: goal),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _GoalActionButton(
                            label: goal.isPaused ? 'Resume' : 'Pause',
                            onPressed: () => _togglePause(context, goal),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _GoalActionButton(
                            label: 'Archive',
                            onPressed: () => _archive(context, goal),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _GoalActionButton(
                            label: 'Allocate',
                            onPressed: () => showGoalMovementForm(
                              context,
                              goal: goal,
                              isAllocation: true,
                            ),
                            isEnabled:
                                !goal.isPaused &&
                                saved < goal.targetCentavos &&
                                controller.availableSavingsCentavos > 0,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _GoalActionButton(
                            label: 'Release',
                            onPressed: () => showGoalMovementForm(
                              context,
                              goal: goal,
                              isAllocation: false,
                            ),
                            isEnabled: saved > 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      goal.isPaused
                          ? saved > 0
                                ? 'Paused goal · Resume to allocate. You can still release allocated savings.'
                                : 'Paused goal · Resume to allocate. No savings are currently allocated to release.'
                          : saved >= goal.targetCentavos
                          ? 'Goal reached · Release allocated savings to make it available again.'
                          : controller.availableSavingsCentavos <= 0
                          ? saved > 0
                                ? 'No available savings to allocate. Add a deposit or release savings from another goal.'
                                : 'No available savings to allocate or goal balance to release. Add a deposit to get started.'
                          : saved <= 0
                          ? 'No goal allocation to release yet. Allocate available savings or assign a deposit to this goal.'
                          : 'Allocation and release move savings internally; total savings and deposit XP do not change.',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                  Text(
                    'Goal transactions',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  if (transactions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'No recent transactions.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    )
                  else
                    ...transactions.map(
                      (transaction) => Column(
                        children: [
                          TransactionListTile(
                            transaction: transaction,
                            showDate: true,
                            onTap: () =>
                                showTransactionDetails(context, transaction),
                          ),
                          const Divider(height: 1),
                        ],
                      ),
                    ),
                  const SizedBox(height: 22),
                  Text(
                    'Allocation history',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  GoalAllocationHistory(movements: allocationMovements),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openTransaction(
    BuildContext context,
    SavingsGoal goal,
    TransactionKind kind,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            TransactionFormScreen(initialKind: kind, initialGoalId: goal.id),
      ),
    );
  }

  Future<void> _togglePause(BuildContext context, SavingsGoal goal) async {
    try {
      await context.read<AppController>().setGoalPaused(
        goal.id,
        isPaused: !goal.isPaused,
      );
    } on AccountRepositoryException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    }
  }

  Future<void> _archive(BuildContext context, SavingsGoal goal) async {
    final saved = context.read<AppController>().savedForGoalCentavos(goal.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive goal?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              goal.name,
              style: Theme.of(dialogContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${formatPhp(saved)} saved · ${formatPhp(goal.targetCentavos)} target',
            ),
            const SizedBox(height: 16),
            const Text(
              'This goal leaves your active list. Remaining allocations return to available savings; transaction history stays recorded.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep goal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Archive goal',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    try {
      await context.read<AppController>().archiveGoal(goal.id);
      if (context.mounted) Navigator.of(context).pop();
    } on AccountRepositoryException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _GoalSummaryCard extends StatelessWidget {
  const _GoalSummaryCard({
    required this.goal,
    required this.savedCentavos,
    required this.remainingCentavos,
  });

  final SavingsGoal goal;
  final int savedCentavos;
  final int remainingCentavos;

  @override
  Widget build(BuildContext context) {
    final percent = goalProgressPercent(savedCentavos, goal.targetCentavos);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(goal.name, style: Theme.of(context).textTheme.titleMedium),
          if (goal.isArchived) ...[
            const SizedBox(height: 4),
            const Text(
              'Archived · view-only',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ] else if (goal.isPaused) ...[
            const SizedBox(height: 4),
            const Text(
              'Paused',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '$percent% complete',
            style: const TextStyle(
              color: AppColors.muted,
              fontFamily: 'monospace',
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: 8,
              backgroundColor: AppColors.track,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _GoalAmount(label: 'Saved', value: savedCentavos),
              ),
              Expanded(
                child: _GoalAmount(
                  label: 'Remaining',
                  value: remainingCentavos,
                ),
              ),
            ],
          ),
          if (goal.targetDate != null) ...[
            const SizedBox(height: 16),
            Text(
              'Target date · ${formatDate(goal.targetDate!)}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          if (goal.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              goal.description,
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalAmount extends StatelessWidget {
  const _GoalAmount({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: AppColors.muted,
          fontFamily: 'monospace',
          fontSize: 11,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        formatPhp(value),
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20),
      ),
    ],
  );
}

class _GoalActionButton extends StatelessWidget {
  const _GoalActionButton({
    required this.label,
    required this.onPressed,
    this.isEnabled = true,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: isEnabled ? onPressed : null,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.ink,
      backgroundColor: AppColors.paper,
      side: const BorderSide(color: AppColors.border),
      minimumSize: const Size.fromHeight(42),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}
