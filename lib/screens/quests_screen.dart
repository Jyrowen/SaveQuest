import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../data/quest_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../widgets/app_controls.dart';
import 'history_screen.dart';
import 'transaction_form_screen.dart';

enum _QuestTab { daily, weekly, milestone }
enum _QuestAction { start, abandon, addSavings, reviewHistory, openGoals, dailyQuests }

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key, this.onOpenMilestones});

  final VoidCallback? onOpenMilestones;

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  _QuestTab _selectedTab = _QuestTab.daily;
  Timer? _periodRefresh;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedulePeriodRefresh();
  }

  void _schedulePeriodRefresh() {
    if (_periodRefresh != null) return;
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _periodRefresh = Timer(nextMidnight.difference(now), () {
      _periodRefresh = null;
      if (!mounted) return;
      context.read<AppController>().refreshQuestProgress();
      _schedulePeriodRefresh();
    });
  }

  @override
  void dispose() {
    _periodRefresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final cadence = switch (_selectedTab) {
      _QuestTab.daily => QuestCadence.daily,
      _QuestTab.weekly => QuestCadence.weekly,
      _QuestTab.milestone => QuestCadence.milestone,
    };
    final quests = QuestDefinition.all
        .where((definition) => definition.cadence == cadence)
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _QuestTabButton(
                    label: 'Daily',
                    selected: _selectedTab == _QuestTab.daily,
                    onTap: () => setState(() => _selectedTab = _QuestTab.daily),
                  ),
                  _QuestTabButton(
                    label: 'Weekly',
                    selected: _selectedTab == _QuestTab.weekly,
                    onTap: () => setState(() => _selectedTab = _QuestTab.weekly),
                  ),
                  _QuestTabButton(
                    label: 'Milestone',
                    selected: _selectedTab == _QuestTab.milestone,
                    onTap: () =>
                        setState(() => _selectedTab = _QuestTab.milestone),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _XpSummary(totalXp: controller.totalXp),
              const SizedBox(height: 14),
              ...quests.map((quest) {
                final progress = controller.questProgress(quest.id);
                final isCompleted = controller.isQuestCompleted(quest.id);
                final isStarted = controller.isQuestStarted(quest.id);
                final isAbandoned = controller.isQuestAbandoned(quest.id);
                final status = isCompleted
                    ? 'Completed'
                    : isAbandoned
                    ? 'Available'
                    : isStarted
                    ? 'Active'
                    : 'Available';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _QuestCard(
                    definition: quest,
                    progress: progress,
                    status: status,
                    isCompleted: isCompleted,
                    onTap: () => _openQuest(quest),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openQuest(QuestDefinition quest) async {
    final action = await _showQuestDetails(context, quest);
    if (!mounted || action == null) return;
    final controller = context.read<AppController>();
    try {
      switch (action) {
        case _QuestAction.start:
          await controller.startQuest(quest.id);
        case _QuestAction.abandon:
          await controller.abandonQuest(quest.id);
        case _QuestAction.addSavings:
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const TransactionFormScreen(
                initialKind: TransactionKind.deposit,
              ),
            ),
          );
        case _QuestAction.reviewHistory:
          await controller.startQuest(QuestId.reviewSpending);
          if (!mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
          );
        case _QuestAction.openGoals:
          widget.onOpenMilestones?.call();
        case _QuestAction.dailyQuests:
          setState(() => _selectedTab = _QuestTab.daily);
      }
    } on AccountRepositoryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }
}

Future<_QuestAction?> _showQuestDetails(
  BuildContext context,
  QuestDefinition definition,
) => showGeneralDialog<_QuestAction>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Dismiss quest details',
  barrierColor: Colors.black.withValues(alpha: 0.12),
  pageBuilder: (dialogContext, _, _) => Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(
          onTap: () => Navigator.of(dialogContext).pop(),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          top: false,
          child: FractionallySizedBox(
            heightFactor: 0.84,
            widthFactor: 1,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: Material(
                color: AppColors.cream,
                child: _QuestDetailsPanel(definition: definition),
              ),
            ),
          ),
        ),
      ),
    ],
  ),
);

class _QuestDetailsPanel extends StatelessWidget {
  const _QuestDetailsPanel({required this.definition});

  final QuestDefinition definition;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final progress = controller.questProgress(definition.id);
    final completed = controller.isQuestCompleted(definition.id);
    final started = controller.isQuestStarted(definition.id);
    final abandoned = controller.isQuestAbandoned(definition.id);
    final restartAutoQuest = abandoned &&
        definition.cadence != QuestCadence.milestone;
    final action = restartAutoQuest
        ? _QuestAction.start
        : switch (definition.id) {
      QuestId.saveTwentyToday ||
      QuestId.saveHundredThisWeek ||
      QuestId.depositThreeDays => _QuestAction.addSavings,
      QuestId.recordDeposit => started
          ? _QuestAction.addSavings
          : _QuestAction.start,
      QuestId.reviewSpending => _QuestAction.reviewHistory,
      QuestId.completeThreeDaily => _QuestAction.dailyQuests,
      QuestId.emergencyFundHalf ||
      QuestId.goalThreeQuarters ||
      QuestId.firstCompletedGoal => _QuestAction.openGoals,
    };
    final actionLabel = restartAutoQuest
        ? 'Start Quest'
        : switch (definition.id) {
      QuestId.saveTwentyToday ||
      QuestId.saveHundredThisWeek ||
      QuestId.depositThreeDays => 'Add savings',
      QuestId.recordDeposit => started ? 'Add savings' : 'Start Quest',
      QuestId.reviewSpending => completed ? 'Reviewed' : 'Review history',
      QuestId.completeThreeDaily => 'View daily quests',
      QuestId.emergencyFundHalf ||
      QuestId.goalThreeQuarters ||
      QuestId.firstCompletedGoal => 'View savings goals',
    };

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 12, bottom: 8),
          child: SizedBox(
            width: 40,
            height: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.all(Radius.circular(3)),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  definition.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 14),
                Text(
                  definition.description,
                  style: const TextStyle(
                    color: AppColors.muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _QuestDetailLine(
                        label: 'Requirement',
                                      value: _requirementText(definition, controller),
                      ),
                      _QuestDetailLine(
                        label: 'Deadline',
                        value: definition.deadline,
                      ),
                      _QuestDetailLine(
                        label: 'Reward',
                        value: '${definition.rewardXp} XP',
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Progress',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontFamily: 'monospace',
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Text(
                      _progressLabel(progress),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress.fraction,
                    minHeight: 8,
                    backgroundColor: AppColors.track,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: completed ? 'Quest completed' : actionLabel,
                  onPressed: completed
                      ? null
                      : () => Navigator.of(context).pop(action),
                ),
                if (!completed &&
                    !abandoned &&
                    !started &&
                    definition.cadence == QuestCadence.milestone) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_QuestAction.start),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Start Quest'),
                  ),
                ] else if (!completed &&
                    definition.canAbandon &&
                    started &&
                    !abandoned) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_QuestAction.abandon),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Abandon Quest'),
                  ),
                ] else if (!completed &&
                    abandoned &&
                    definition.cadence == QuestCadence.milestone) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_QuestAction.start),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Start Quest'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.definition,
    required this.progress,
    required this.status,
    required this.isCompleted,
    required this.onTap,
  });

  final QuestDefinition definition;
  final QuestProgress progress;
  final String status;
  final bool isCompleted;
  final VoidCallback onTap;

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
                    definition.title,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  status,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${_progressLabel(progress)} · ${definition.rewardXp} XP',
              style: const TextStyle(
                color: AppColors.muted,
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.fraction,
                minHeight: 8,
                backgroundColor: AppColors.track,
                color: isCompleted ? AppColors.success : AppColors.gold,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _XpSummary extends StatelessWidget {
  const _XpSummary({required this.totalXp});

  final int totalXp;

  @override
  Widget build(BuildContext context) {
    final progress = totalXp % 100;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quest progress',
            style: TextStyle(
              color: AppColors.muted,
              fontFamily: 'monospace',
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$totalXp XP earned',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            'Level ${totalXp ~/ 100 + 1} · $progress / 100 XP',
            style: const TextStyle(
              color: AppColors.muted,
              fontFamily: 'monospace',
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress / 100,
              minHeight: 8,
              backgroundColor: AppColors.track,
              color: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestTabButton extends StatelessWidget {
  const _QuestTabButton({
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
              color: selected ? AppColors.goldDark : AppColors.border,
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

class _QuestDetailLine extends StatelessWidget {
  const _QuestDetailLine({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(
      border: isLast
          ? null
          : const Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontFamily: 'monospace',
              fontSize: 11,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

String _progressLabel(QuestProgress progress) {
  final current = progress.current;
  final target = progress.target;
  return switch (progress.unit) {
    QuestProgressUnit.centavos =>
      '${formatPhp(current)} / ${formatPhp(target)}',
    QuestProgressUnit.deposits => '$current / $target deposits',
    QuestProgressUnit.days => '$current / $target days',
    QuestProgressUnit.reviews => '$current / $target reviews',
    QuestProgressUnit.percent => '$current% / $target%',
    QuestProgressUnit.goals => '$current / $target goals',
    QuestProgressUnit.challenges => '$current / $target challenges',
  };
}

String _requirementText(
  QuestDefinition definition,
  AppController controller,
) {
  if (definition.id == QuestId.emergencyFundHalf) {
    for (final goal in controller.account!.records.goals) {
      if (!goal.isArchived &&
          goal.name.trim().toLowerCase() == 'emergency fund') {
        final halfTarget = (goal.targetCentavos + 1) ~/ 2;
        return 'Save ${formatPhp(halfTarget)} in the fund';
      }
    }
  }
  return definition.requirement;
}
