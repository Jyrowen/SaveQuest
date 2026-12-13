import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../screens/transaction_form_screen.dart';
import 'app_controls.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      ?trailing,
    ],
  );
}

class GoalProgressCard extends StatelessWidget {
  const GoalProgressCard({
    super.key,
    required this.goal,
    required this.savedCentavos,
    this.onTap,
  });

  final SavingsGoal goal;
  final int savedCentavos;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final percent = goalProgressPercent(savedCentavos, goal.targetCentavos);
    return Material(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal.name,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                  if (goal.isPaused)
                    const Text(
                      'Paused',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    )
                  else
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${formatPhp(savedCentavos)} / ${formatPhp(goal.targetCentavos)}',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: percent / 100,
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
}

class TransactionListTile extends StatelessWidget {
  const TransactionListTile({
    super.key,
    required this.transaction,
    this.goalName,
    this.showDate = true,
    this.onTap,
  });

  final SavingsTransaction transaction;
  final String? goalName;
  final bool showDate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDeposit = transaction.kind == TransactionKind.deposit;
    final color = isDeposit ? AppColors.success : AppColors.danger;
    final prefix = isDeposit ? '+' : '-';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(
              isDeposit ? Icons.south_outlined : Icons.north_outlined,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(transaction.category),
                  if (showDate) ...[
                    const SizedBox(height: 4),
                    Text(
                      [formatDate(transaction.date), ?goalName].join(' · '),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$prefix${formatPhp(transaction.amountCentavos)}',
              style: TextStyle(
                color: color,
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showTransactionDetails(
  BuildContext context,
  SavingsTransaction transaction,
) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss transaction details',
    barrierColor: Colors.black.withValues(alpha: 0.12),
    pageBuilder: (sheetContext, _, _) => Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.of(sheetContext).pop(),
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
                  child: TransactionDetailsSheet(
                    transaction: transaction,
                    onEdit: () {
                      Navigator.of(sheetContext).pop();
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                TransactionFormScreen(transaction: transaction),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class TransactionDetailsSheet extends StatefulWidget {
  const TransactionDetailsSheet({
    super.key,
    required this.transaction,
    required this.onEdit,
  });

  final SavingsTransaction transaction;
  final VoidCallback onEdit;

  @override
  State<TransactionDetailsSheet> createState() =>
      _TransactionDetailsSheetState();
}

class _TransactionDetailsSheetState extends State<TransactionDetailsSheet> {
  bool _isDeleting = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final transaction = widget.transaction;
    final goals = context.watch<AppController>().account!.records.goals;
    SavingsGoal? goal;
    for (final item in goals) {
      if (item.id == transaction.goalId) {
        goal = item;
        break;
      }
    }
    final isDeposit = transaction.kind == TransactionKind.deposit;
    final amountColor = isDeposit ? AppColors.success : AppColors.danger;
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Transaction Details',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                      Text(
                        isDeposit ? 'Deposit' : 'Withdrawal',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${isDeposit ? '+' : '-'}${formatPhp(transaction.amountCentavos)}',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: amountColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DetailLine(label: 'Date', value: formatDate(transaction.date)),
                _DetailLine(label: 'Category', value: transaction.category),
                _DetailLine(label: 'Goal', value: goal?.name ?? 'Unassigned'),
                _DetailLine(
                  label: 'Note',
                  value: transaction.note.isEmpty ? '—' : transaction.note,
                ),
                FormError(message: _errorMessage),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Edit',
                        onPressed: _isDeleting ? null : widget.onEdit,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isDeleting ? null : _delete,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isDeleting
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _delete() async {
    final transaction = widget.transaction;
    final isDeposit = transaction.kind == TransactionKind.deposit;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text(
          '${isDeposit ? 'Deposit' : 'Withdrawal'} · '
          '${formatPhp(transaction.amountCentavos)}\n'
          '${formatDate(transaction.date)} · ${transaction.category}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep transaction'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });
    try {
      await context.read<AppController>().deleteTransaction(transaction.id);
      if (mounted) Navigator.of(context).pop();
    } on AccountRepositoryException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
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
        const SizedBox(width: 12),
        Flexible(child: Text(value, textAlign: TextAlign.end)),
      ],
    ),
  );
}
