import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../utils/money_input.dart';
import '../widgets/app_controls.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.initialKind = TransactionKind.deposit,
    this.initialGoalId,
    this.transaction,
  });

  final TransactionKind initialKind;
  final String? initialGoalId;
  final SavingsTransaction? transaction;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  final _noteController = TextEditingController();
  late TransactionKind _kind;
  late DateTime _date;
  String? _goalId;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    _kind = transaction?.kind ?? widget.initialKind;
    _date = transaction?.date ?? DateTime.now();
    _goalId = transaction?.goalId ?? widget.initialGoalId;
    if (transaction != null) {
      _amountController.text = _amountForInput(transaction.amountCentavos);
      _categoryController.text = transaction.category;
      _noteController.text = transaction.note;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 20),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _save() async {
    normalizeMoneyController(_amountController);
    if (!_formKey.currentState!.validate()) return;
    final amountCentavos = parseCentavos(_amountController.text)!;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final controller = context.read<AppController>();
      final transaction = widget.transaction;
      if (transaction == null) {
        await controller.addTransaction(
          kind: _kind,
          amountCentavos: amountCentavos,
          category: _categoryController.text,
          date: _date,
          goalId: _goalId,
          note: _noteController.text,
        );
      } else {
        await controller.updateTransaction(
          transactionId: transaction.id,
          kind: _kind,
          amountCentavos: amountCentavos,
          category: _categoryController.text,
          date: _date,
          goalId: _goalId,
          note: _noteController.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on AccountRepositoryException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final account = controller.account!;
    final currentTransaction = widget.transaction;
    final oldGoalIsArchived = currentTransaction?.goalId != null &&
        account.records.goals.any(
          (goal) =>
              goal.id == currentTransaction!.goalId && goal.isArchived,
        );
    final transactionContributionToAvailable =
        currentTransaction == null ||
            (currentTransaction.goalId != null && !oldGoalIsArchived)
        ? 0
        : currentTransaction.signedAmountCentavos;
    final availableWithoutCurrent =
        account.records.availableSavingsCentavos -
        transactionContributionToAvailable;
    final goalSavingsWithoutCurrent = _goalId == null
        ? 0
        : account.records.savedForGoalCentavos(_goalId!) -
              (currentTransaction?.goalId == _goalId
                  ? currentTransaction!.signedAmountCentavos
                  : 0);
    final goalOptions = account.records.goals.where((goal) {
      return !goal.isArchived || goal.id == currentTransaction?.goalId;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageTitleBar(
                      title: _isEditing ? 'Edit Transaction' : 'Add Transaction',
                      onBack: () => Navigator.of(context).pop(),
                    ),
                    if (!_isEditing) ...[
                      const SizedBox(height: 20),
                      _TransactionKindToggle(
                        kind: _kind,
                        onChanged: (kind) => setState(() => _kind = kind),
                      ),
                    ],
                    const SizedBox(height: 22),
                    LabeledTextField(
                      label: 'Amount',
                      controller: _amountController,
                      hint: '0.00',
                      prefixText: '₱  ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      moneyInput: true,
                      validator: (value) {
                        final amount = value == null ? null : parseCentavos(value);
                        return amount == null || amount <= 0
                            ? 'Enter a valid amount greater than zero.'
                            : null;
                      },
                    ),
                    if (_kind == TransactionKind.withdrawal) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Available savings: ${formatPhp(availableWithoutCurrent)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      if (_goalId != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Available in goal: ${formatPhp(goalSavingsWithoutCurrent)}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 20),
                    LabeledTextField(
                      label: 'Category',
                      controller: _categoryController,
                      hint: 'e.g. Allowance',
                      textCapitalization: TextCapitalization.words,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter a category.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Goal (optional)',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _goalId ?? '',
                      decoration: const InputDecoration(hintText: 'Unassigned'),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Unassigned'),
                        ),
                        ...goalOptions.map(
                          (goal) => DropdownMenuItem(
                            value: goal.id,
                            child: Text(
                              '${goal.name}${goal.isPaused ? ' · Paused' : ''}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _goalId = value == null || value.isEmpty ? null : value),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Date',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _selectDate,
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        foregroundColor: AppColors.muted,
                        backgroundColor: AppColors.paper,
                        side: const BorderSide(color: AppColors.border),
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(formatDate(_date)),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Note',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _noteController,
                      minLines: 3,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(hintText: 'Add a note...'),
                    ),
                    FormError(message: _errorMessage),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: _isEditing ? 'Save Changes' : 'Save Transaction',
                      isLoading: _isSaving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _amountForInput(int centavos) {
    return formatMoneyInput(centavos);
  }
}

class _TransactionKindToggle extends StatelessWidget {
  const _TransactionKindToggle({required this.kind, required this.onChanged});

  final TransactionKind kind;
  final ValueChanged<TransactionKind> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        _KindButton(
          label: 'Deposit',
          selected: kind == TransactionKind.deposit,
          onTap: () => onChanged(TransactionKind.deposit),
        ),
        _KindButton(
          label: 'Withdrawal',
          selected: kind == TransactionKind.withdrawal,
          onTap: () => onChanged(TransactionKind.withdrawal),
        ),
      ],
    ),
  );
}

class _KindButton extends StatelessWidget {
  const _KindButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: SizedBox(
      height: 44,
      child: selected
          ? FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(label),
            )
          : TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: Text(label),
            ),
    ),
  );
}
