import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../data/financial_models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import '../utils/money_input.dart';
import '../widgets/app_controls.dart';

class GoalFormScreen extends StatefulWidget {
  const GoalFormScreen({super.key, this.goal});

  final SavingsGoal? goal;

  @override
  State<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<GoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _targetDate;
  bool _isSaving = false;
  bool _draftLoaded = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    if (goal != null) {
      _nameController.text = goal.name;
      _targetController.text = _amountForInput(goal.targetCentavos);
      _descriptionController.text = goal.description;
      _targetDate = goal.targetDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_draftLoaded || widget.goal != null) return;
    _draftLoaded = true;
    final account = context.read<AppController>().account!;
    _nameController.text = account.firstGoalDraftName ?? '';
    final draftTarget = account.firstGoalDraftTargetCentavos;
    if (draftTarget != null) {
      _targetController.text = formatMoneyInput(draftTarget);
    }
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 20),
    );
    if (date != null && mounted) setState(() => _targetDate = date);
  }

  Future<void> _save() async {
    normalizeMoneyController(_targetController);
    if (!_formKey.currentState!.validate()) return;
    final targetCentavos = parseCentavos(_targetController.text)!;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final controller = context.read<AppController>();
      final goal = widget.goal;
      if (goal == null) {
        await controller.createGoal(
          name: _nameController.text,
          targetCentavos: targetCentavos,
          targetDate: _targetDate,
          description: _descriptionController.text,
        );
      } else {
        await controller.updateGoal(
          goalId: goal.id,
          name: _nameController.text,
          targetCentavos: targetCentavos,
          targetDate: _targetDate,
          description: _descriptionController.text,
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
  Widget build(BuildContext context) => Scaffold(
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
                    title: widget.goal == null ? 'Create Goal' : 'Edit Goal',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 32),
                  LabeledTextField(
                    label: 'Goal name',
                    controller: _nameController,
                    hint: 'e.g. New laptop',
                    textCapitalization: TextCapitalization.words,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a name for your goal.'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  LabeledTextField(
                    label: 'Target amount',
                    controller: _targetController,
                    hint: '0.00',
                    prefixText: '₱  ',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    moneyInput: true,
                    validator: (value) {
                      final amount = value == null ? null : parseCentavos(value);
                      return amount == null || amount <= 0
                          ? 'Enter a valid PHP target greater than zero.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Target date (optional)',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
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
                          child: Text(
                            _targetDate == null
                                ? 'Select a date'
                                : formatDate(_targetDate!),
                          ),
                        ),
                      ),
                      if (_targetDate != null)
                        IconButton(
                          onPressed: () => setState(() => _targetDate = null),
                          icon: const Icon(Icons.close, size: 18),
                          tooltip: 'Clear target date',
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  LabeledTextField(
                    label: 'Description (optional)',
                    controller: _descriptionController,
                    hint: 'Why is this important?',
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  FormError(message: _errorMessage),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Save Goal',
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

  String _amountForInput(int centavos) {
    return formatMoneyInput(centavos);
  }
}
