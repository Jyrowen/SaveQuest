import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../widgets/app_controls.dart';
import '../widgets/financial_widgets.dart';

enum _HistoryFilter { all, deposits, withdrawals }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;
  bool _reviewVisitRecorded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reviewVisitRecorded) return;
    _reviewVisitRecorded = true;
    _recordHistoryVisit(context.read<AppController>());
  }

  Future<void> _recordHistoryVisit(AppController controller) async {
    try {
      await controller.visitTransactionHistory();
    } on AccountRepositoryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = context.watch<AppController>().account!.records;
    final transactions = records.transactions.where((transaction) {
      return switch (_filter) {
        _HistoryFilter.all => true,
        _HistoryFilter.deposits =>
          transaction.kind == TransactionKind.deposit,
        _HistoryFilter.withdrawals =>
          transaction.kind == TransactionKind.withdrawal,
      };
    }).toList()
      ..sort((left, right) => right.date.compareTo(left.date));
    final grouped = <String, List<SavingsTransaction>>{};
    for (final transaction in transactions) {
      grouped
          .putIfAbsent(formatDate(transaction.date), () => [])
          .add(transaction);
    }
    final goalNames = {for (final goal in records.goals) goal.id: goal.name};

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
                    title: 'History',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: 'All',
                        selected: _filter == _HistoryFilter.all,
                        onTap: () =>
                            setState(() => _filter = _HistoryFilter.all),
                      ),
                      _FilterChip(
                        label: 'Deposits',
                        selected: _filter == _HistoryFilter.deposits,
                        onTap: () =>
                            setState(() => _filter = _HistoryFilter.deposits),
                      ),
                      _FilterChip(
                        label: 'Withdrawals',
                        selected: _filter == _HistoryFilter.withdrawals,
                        onTap: () => setState(
                          () => _filter = _HistoryFilter.withdrawals,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (transactions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Text(
                        _filter == _HistoryFilter.withdrawals
                            ? 'No withdrawals yet.'
                            : _filter == _HistoryFilter.deposits
                            ? 'No deposits yet.'
                            : 'No transactions yet.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    )
                  else
                    ...grouped.entries.expand(
                      (entry) => [
                        Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 4),
                          child: Text(
                            entry.key,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontFamily: 'monospace',
                              fontSize: 12,
                            ),
                          ),
                        ),
                        ...entry.value.map(
                          (transaction) => Column(
                            children: [
                              TransactionListTile(
                                transaction: transaction,
                                goalName: transaction.goalId == null
                                    ? null
                                    : goalNames[transaction.goalId],
                                onTap: () => showTransactionDetails(
                                  context,
                                  transaction,
                                ),
                              ),
                              const Divider(height: 1),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    selectedColor: AppColors.gold,
    backgroundColor: AppColors.paper,
    side: const BorderSide(color: AppColors.border),
    labelStyle: TextStyle(
      color: selected ? AppColors.ink : AppColors.muted,
      fontSize: 12,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}
