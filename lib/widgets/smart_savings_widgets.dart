import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../data/local_account.dart';
import '../data/smart_savings.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../utils/money_input.dart';
import 'app_controls.dart';

Future<void> showAllocationPlanner(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cream,
    builder: (_) => const _AllocationPlannerSheet(),
  );
}

Future<void> showGoalMovementForm(
  BuildContext context, {
  required SavingsGoal goal,
  required bool isAllocation,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cream,
    builder: (_) => _GoalMovementSheet(goal: goal, isAllocation: isAllocation),
  );
}

class GoalSavingsPlan extends StatelessWidget {
  const GoalSavingsPlan({
    super.key,
    required this.goal,
    required this.savedCentavos,
  });

  final SavingsGoal goal;
  final int savedCentavos;

  @override
  Widget build(BuildContext context) {
    final suggestion = calculateGoalSavingsSuggestion(
      goal: goal,
      savedCentavos: savedCentavos,
      now: DateTime.now(),
    );
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Savings plan', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 5),
          if (suggestion.isComplete)
            const Text(
              'Goal reached. Any remaining allocation can stay available.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            )
          else if (suggestion.isDeadlinePassed)
            const Text(
              'The target date has passed. Update it to recalculate suggestions.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            )
          else if (!suggestion.hasDeadline)
            Text(
              '${formatPhp(suggestion.remainingCentavos)} remaining · '
              'Set an optional deadline for daily and weekly suggestions.',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            )
          else
            Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                _SuggestionAmount(
                  label: 'Daily',
                  amount: suggestion.dailyCentavos!,
                ),
                _SuggestionAmount(
                  label: 'Weekly',
                  amount: suggestion.weeklyCentavos!,
                ),
                Text(
                  '${suggestion.daysRemaining} days left',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SuggestionAmount extends StatelessWidget {
  const _SuggestionAmount({required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Text(
    '$label · ${formatPhp(amount)}',
    style: const TextStyle(
      fontFamily: 'monospace',
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  );
}

class RoundUpCalculator extends StatefulWidget {
  const RoundUpCalculator({super.key});

  @override
  State<RoundUpCalculator> createState() => _RoundUpCalculatorState();
}

class _RoundUpCalculatorState extends State<RoundUpCalculator> {
  final _expenseController = TextEditingController();
  int _incrementCentavos = roundUpIncrementsCentavos.first;
  String? _errorMessage;

  @override
  void dispose() {
    _expenseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expenseText = _expenseController.text.trim();
    final expense = parseCentavos(expenseText);
    final invalidExpense = expenseText.isNotEmpty && expense == null;
    final difference = expense == null
        ? null
        : calculateRoundUpCentavos(
            expenseCentavos: expense,
            incrementCentavos: _incrementCentavos,
          );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Round-up calculator',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 5),
          const Text(
            'Enter an expense amount manually. Nothing is recorded until you confirm you set the difference aside.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('round-up-expense'),
            controller: _expenseController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Expense amount',
              prefixText: '₱ ',
              hintText: '0.00',
              errorText: invalidExpense
                  ? 'Enter a valid amount with at most two decimal places.'
                  : null,
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            key: const Key('round-up-increment'),
            isExpanded: true,
            initialValue: _incrementCentavos,
            decoration: const InputDecoration(labelText: 'Round up to'),
            items: [
              for (final increment in roundUpIncrementsCentavos)
                DropdownMenuItem(
                  value: increment,
                  child: Text(formatPhp(increment)),
                ),
            ],
            onChanged: (value) => setState(() {
              _incrementCentavos = value ?? roundUpIncrementsCentavos.first;
              _errorMessage = null;
            }),
          ),
          if (difference != null) ...[
            const SizedBox(height: 10),
            Text(
              difference == 0
                  ? 'Already at this increment · no round-up suggested'
                  : 'Suggested savings · ${formatPhp(difference)}',
              style: const TextStyle(
                color: AppColors.ink,
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ],
          FormError(message: _errorMessage),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: difference == null || difference == 0
                ? null
                : () => _confirmAndRecord(difference),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size.fromHeight(46),
            ),
            child: const Text('Confirm set-aside amount'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndRecord(int difference) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record round-up savings?'),
        content: Text(
          'Add ${formatPhp(difference)} as a deposit only if you have already set this amount aside.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not yet'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('I set it aside'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AppController>().addTransaction(
        kind: TransactionKind.deposit,
        amountCentavos: difference,
        category: 'Round-up savings',
        date: DateTime.now(),
        note: 'Manual round-up to ${formatPhp(_incrementCentavos)}',
      );
      if (mounted) {
        setState(() {
          _expenseController.clear();
          _errorMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Round-up deposit recorded.')),
        );
      }
    } on AccountRepositoryException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    }
  }
}

class _AllocationPlannerSheet extends StatefulWidget {
  const _AllocationPlannerSheet();

  @override
  State<_AllocationPlannerSheet> createState() =>
      _AllocationPlannerSheetState();
}

class _AllocationPlannerSheetState extends State<_AllocationPlannerSheet> {
  final _priorityPercentController = TextEditingController(text: '50');
  final _secondaryPercentController = TextEditingController(text: '30');
  AllocationPresetType _preset = AllocationPresetType.balanced;
  String? _priorityGoalId;
  String? _secondaryGoalId;
  GoalAllocationPreview? _preview;
  String? _errorMessage;
  bool _isApplying = false;

  @override
  void dispose() {
    _priorityPercentController.dispose();
    _secondaryPercentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final records = context.watch<AppController>().account!.records;
    final eligibleGoals = records.goals.where((goal) {
      return !goal.isArchived &&
          !goal.isPaused &&
          records.savedForGoalCentavos(goal.id) < goal.targetCentavos;
    }).toList();
    final percentages = _currentPercentages();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Allocation plan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Available savings · ${formatPhp(records.availableSavingsCentavos)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 16),
                if (eligibleGoals.isEmpty)
                  const _AllocationEmptyState()
                else ...[
                  DropdownButtonFormField<AllocationPresetType>(
                    isExpanded: true,
                    initialValue: _preset,
                    decoration: const InputDecoration(labelText: 'Preset'),
                    items: const [
                      DropdownMenuItem(
                        value: AllocationPresetType.balanced,
                        child: Text('Balanced · 50 / 30 / 20'),
                      ),
                      DropdownMenuItem(
                        value: AllocationPresetType.goalFocused,
                        child: Text('Goal-focused · 70 / 20 / 10'),
                      ),
                      DropdownMenuItem(
                        value: AllocationPresetType.flexible,
                        child: Text('Flexible · 30 / 20 / 50'),
                      ),
                      DropdownMenuItem(
                        value: AllocationPresetType.custom,
                        child: Text('Custom percentages'),
                      ),
                    ],
                    onChanged: (value) => setState(() {
                      _preset = value ?? AllocationPresetType.balanced;
                      final values = AllocationPercentages.forPreset(_preset);
                      _priorityPercentController.text = values.priority
                          .toString();
                      _secondaryPercentController.text = values.secondary
                          .toString();
                      _preview = null;
                      _errorMessage = null;
                    }),
                  ),
                  if (_preset == AllocationPresetType.custom) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _percentField(
                            label: 'Priority %',
                            controller: _priorityPercentController,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _percentField(
                            label: 'Secondary %',
                            controller: _secondaryPercentController,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  _goalDropdown(
                    label: 'Priority goal',
                    value: _priorityGoalId,
                    goals: eligibleGoals,
                    onChanged: (value) => setState(() {
                      _priorityGoalId = value;
                      if (value != null && value == _secondaryGoalId) {
                        _secondaryGoalId = null;
                      }
                      _preview = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  _goalDropdown(
                    label: 'Secondary goal (optional)',
                    value: _secondaryGoalId,
                    goals: eligibleGoals
                        .where((goal) => goal.id != _priorityGoalId)
                        .toList(),
                    onChanged: (value) => setState(() {
                      _secondaryGoalId = value;
                      _preview = null;
                    }),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Priority ${percentages?.priority ?? '—'}% · '
                    'Secondary ${percentages?.secondary ?? '—'}% · '
                    'Available ${percentages?.available ?? '—'}%',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Only incomplete, unpaused goals can receive allocations. Any unused share or amount above a goal target stays available.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                  if (_preview != null) ...[
                    const SizedBox(height: 12),
                    _AllocationPreviewCard(
                      preview: _preview!,
                      goals: eligibleGoals,
                    ),
                  ],
                ],
                FormError(message: _errorMessage),
                const SizedBox(height: 14),
                if (eligibleGoals.isNotEmpty)
                  Row(
                    children: [
                      if (_preview != null && _preview!.allocations.isNotEmpty)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isApplying ? null : _applyPreview,
                            child: const Text('Confirm allocation'),
                          ),
                        ),
                      if (_preview != null && _preview!.allocations.isNotEmpty)
                        const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: _preview == null
                              ? 'Preview plan'
                              : 'Edit plan',
                          isLoading: _isApplying,
                          onPressed: _preview == null
                              ? () => _createPreview(records)
                              : () => setState(() => _preview = null),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _percentField({
    required String label,
    required TextEditingController controller,
  }) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(labelText: label, suffixText: '%'),
    onChanged: (_) => setState(() {
      _preview = null;
      _errorMessage = null;
    }),
  );

  Widget _goalDropdown({
    required String label,
    required String? value,
    required List<SavingsGoal> goals,
    required ValueChanged<String?> onChanged,
  }) => DropdownButtonFormField<String>(
    isExpanded: true,
    key: Key(
      label == 'Priority goal'
          ? 'allocation-priority-goal'
          : 'allocation-secondary-goal',
    ),
    initialValue: value ?? '',
    decoration: InputDecoration(labelText: label),
    items: [
      const DropdownMenuItem(
        value: '',
        child: Text('Keep this share available'),
      ),
      ...goals.map(
        (goal) => DropdownMenuItem(
          value: goal.id,
          child: Text(goal.name, overflow: TextOverflow.ellipsis),
        ),
      ),
    ],
    onChanged: (choice) =>
        onChanged(choice == null || choice.isEmpty ? null : choice),
  );

  AllocationPercentages? _currentPercentages() {
    if (_preset != AllocationPresetType.custom) {
      return AllocationPercentages.forPreset(_preset);
    }
    final priority = int.tryParse(_priorityPercentController.text);
    final secondary = int.tryParse(_secondaryPercentController.text);
    if (priority == null || secondary == null) return null;
    final result = AllocationPercentages(
      priority: priority,
      secondary: secondary,
    );
    return result.isValid ? result : null;
  }

  void _createPreview(AccountRecords records) {
    final percentages = _currentPercentages();
    if (percentages == null) {
      setState(
        () => _errorMessage =
            'Percentages must be whole numbers totaling at most 100.',
      );
      return;
    }
    if (records.availableSavingsCentavos <= 0) {
      setState(() {
        _preview = null;
        _errorMessage = 'No available savings to allocate. Add a deposit or release savings from another goal.';
      });
      return;
    }
    try {
      final preview = previewGoalAllocation(
        records: records,
        priorityGoalId: _priorityGoalId,
        secondaryGoalId: _secondaryGoalId,
        percentages: percentages,
      );
      setState(() {
        _preview = preview;
        _errorMessage = preview.allocations.isEmpty
            ? 'Choose at least one goal with room below its target.'
            : null;
      });
    } on ArgumentError catch (error) {
      setState(() => _errorMessage = error.message.toString());
    } on StateError catch (error) {
      setState(() => _errorMessage = error.message);
    }
  }

  Future<void> _applyPreview() async {
    final preview = _preview;
    if (preview == null || preview.allocations.isEmpty) return;
    final goals = context.read<AppController>().account!.records.goals;
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Apply this allocation?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in preview.allocations.entries)
              Text(
                '${_goalName(goals, entry.key)} · ${formatPhp(entry.value)}',
              ),
            const SizedBox(height: 10),
            Text(
              'Stays available · ${formatPhp(preview.availableAfterCentavos)}',
            ),
            const SizedBox(height: 10),
            const Text(
              'This records internal movements only. Total savings will not change and no deposit XP is earned.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Review'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Apply allocation'),
          ),
        ],
      ),
    );
    if (confirmation != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isApplying = true;
      _errorMessage = null;
    });
    try {
      await context.read<AppController>().allocateToGoals(
        preview.allocations,
        source: _preset == AllocationPresetType.custom
            ? AllocationMovementSource.manual
            : AllocationMovementSource.preset,
      );
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Allocation saved. Total savings are unchanged.'),
          ),
        );
        Navigator.of(context).pop();
      }
    } on AccountRepositoryException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }
}

class _AllocationPreviewCard extends StatelessWidget {
  const _AllocationPreviewCard({required this.preview, required this.goals});

  final GoalAllocationPreview preview;
  final List<SavingsGoal> goals;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Preview', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        for (final entry in preview.allocations.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(child: Text(_goalName(goals, entry.key))),
                Text(formatPhp(entry.value)),
              ],
            ),
          ),
        const Divider(height: 16),
        Row(
          children: [
            const Expanded(child: Text('Available after allocation')),
            Text(formatPhp(preview.availableAfterCentavos)),
          ],
        ),
      ],
    ),
  );
}

String _goalName(List<SavingsGoal> goals, String goalId) {
  for (final goal in goals) {
    if (goal.id == goalId) return goal.name;
  }
  return 'Savings goal';
}

class _AllocationEmptyState extends StatelessWidget {
  const _AllocationEmptyState();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: const Text(
      'Create an incomplete, unpaused goal before planning allocations. Available savings will remain untouched.',
      style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
    ),
  );
}

class _GoalMovementSheet extends StatefulWidget {
  const _GoalMovementSheet({required this.goal, required this.isAllocation});

  final SavingsGoal goal;
  final bool isAllocation;

  @override
  State<_GoalMovementSheet> createState() => _GoalMovementSheetState();
}

class _GoalMovementSheetState extends State<_GoalMovementSheet> {
  final _amountController = TextEditingController();
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final saved = controller.savedForGoalCentavos(widget.goal.id);
    final available = controller.availableSavingsCentavos;
    final goalRemaining = (widget.goal.targetCentavos - saved).clamp(
      0,
      widget.goal.targetCentavos,
    );
    final maximum =
        widget.goal.isArchived || (widget.isAllocation && widget.goal.isPaused)
        ? 0
        : widget.isAllocation
        ? (available < goalRemaining ? available : goalRemaining)
        : saved;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        18,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.isAllocation ? 'Allocate to goal' : 'Release to available',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            widget.isAllocation
                ? 'Available · ${formatPhp(available)}'
                : 'Goal allocation · ${formatPhp(maximum)}',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isAllocation
                ? 'Moves available savings into this goal. Total savings and deposit XP do not change.'
                : 'Moves this goal allocation back to available savings. Total savings and deposit XP do not change.',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          if (maximum <= 0) ...[
            const SizedBox(height: 8),
            Text(
              widget.goal.isArchived
                  ? 'Archived goals are view-only.'
                  : widget.isAllocation && widget.goal.isPaused
                  ? 'Resume this goal before allocating savings.'
                  : widget.isAllocation && goalRemaining <= 0
                  ? 'This goal has reached its target.'
                  : widget.isAllocation
                  ? 'No available savings to allocate.'
                  : 'This goal has no allocation to release.',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '₱ ',
              hintText: '0.00',
              helperText: maximum > 0
                  ? 'Enter up to ${formatPhp(maximum)}'
                  : null,
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
          FormError(message: _errorMessage),
          const SizedBox(height: 14),
          PrimaryButton(
            label: widget.isAllocation ? 'Review allocation' : 'Review release',
            isLoading: _isSaving,
            onPressed: maximum <= 0 ? null : _save,
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final amount = parseCentavos(_amountController.text);
    if (amount == null || amount <= 0) {
      setState(() => _errorMessage = 'Enter a valid amount greater than zero.');
      return;
    }
    final controller = context.read<AppController>();
    final saved = controller.savedForGoalCentavos(widget.goal.id);
    final available = controller.availableSavingsCentavos;
    final goalRemaining = (widget.goal.targetCentavos - saved).clamp(
      0,
      widget.goal.targetCentavos,
    );
    final maximum =
        widget.goal.isArchived || (widget.isAllocation && widget.goal.isPaused)
        ? 0
        : widget.isAllocation
        ? (available < goalRemaining ? available : goalRemaining)
        : saved;
    if (amount > maximum) {
      setState(
        () => _errorMessage =
            'Enter an amount from ${formatPhp(1)} to ${formatPhp(maximum)}.',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          widget.isAllocation
              ? 'Allocation confirmation'
              : 'Release confirmation',
        ),
        content: Text(
          widget.isAllocation
              ? 'Move ${formatPhp(amount)} from available savings to ${widget.goal.name}? Total savings and deposit XP will not change.'
              : 'Move ${formatPhp(amount)} from ${widget.goal.name} back to available savings? Total savings and deposit XP will not change.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Review'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              widget.isAllocation ? 'Confirm allocation' : 'Confirm release',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      if (widget.isAllocation) {
        await controller.allocateToGoals({widget.goal.id: amount});
      } else {
        await controller.releaseFromGoal(
          goalId: widget.goal.id,
          amountCentavos: amount,
        );
      }
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              widget.isAllocation
                  ? '${formatPhp(amount)} allocated to ${widget.goal.name}.'
                  : '${formatPhp(amount)} released to available savings.',
            ),
          ),
        );
        Navigator.of(context).pop();
      }
    } on AccountRepositoryException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class GoalAllocationHistory extends StatelessWidget {
  const GoalAllocationHistory({super.key, required this.movements});

  final List<GoalAllocationMovement> movements;

  @override
  Widget build(BuildContext context) {
    final ordered = [...movements]..sort((a, b) => b.date.compareTo(a.date));
    if (ordered.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'No internal allocation movements.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      );
    }
    return Column(
      children: [
        for (final movement in ordered)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                Icon(
                  movement.kind == AllocationMovementKind.allocate
                      ? Icons.south_east
                      : Icons.north_west,
                  size: 18,
                  color: movement.kind == AllocationMovementKind.allocate
                      ? AppColors.goldDark
                      : AppColors.muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_movementLabel(movement)),
                      const SizedBox(height: 3),
                      Text(
                        formatDate(movement.date),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontFamily: 'monospace',
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${movement.kind == AllocationMovementKind.allocate ? '+' : '−'}'
                  '${formatPhp(movement.amountCentavos)}',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

String _movementLabel(GoalAllocationMovement movement) {
  if (movement.source == AllocationMovementSource.archive) {
    return 'Released when archived';
  }
  if (movement.source == AllocationMovementSource.migration) {
    return 'Legacy balance adjustment';
  }
  if (movement.kind == AllocationMovementKind.allocate &&
      movement.source == AllocationMovementSource.preset) {
    return 'Savings plan allocation';
  }
  return movement.kind == AllocationMovementKind.allocate
      ? 'Allocated from available'
      : 'Released to available';
}
