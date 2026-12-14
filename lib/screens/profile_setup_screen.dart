import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/money_input.dart';
import '../widgets/app_controls.dart';
import '../widgets/brand_mark.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _goalNameController = TextEditingController();
  final _targetController = TextEditingController();
  bool _isLoading = false;
  bool _skipGoalValidation = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController.text =
        context.read<AppController>().account?.displayName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _goalNameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  String? _validateGoalName(String? value) {
    if (_skipGoalValidation) return null;
    final targetEntered = _targetController.text.trim().isNotEmpty;
    if ((value == null || value.trim().isEmpty) && targetEntered) {
      return 'Enter a name for your first goal.';
    }
    return null;
  }

  String? _validateTarget(String? value) {
    if (_skipGoalValidation) return null;
    final goalNameEntered = _goalNameController.text.trim().isNotEmpty;
    if ((value == null || value.trim().isEmpty) && goalNameEntered) {
      return 'Enter a target or leave both goal fields blank.';
    }
    if (value != null && value.trim().isNotEmpty) {
      final amount = parseCentavos(value);
      if (amount == null || amount <= 0) {
        return 'Enter a valid PHP amount greater than zero.';
      }
    }
    return null;
  }

  Future<void> _finish({bool skipGoal = false}) async {
    normalizeMoneyController(_targetController);
    _skipGoalValidation = skipGoal;
    final isValid = _formKey.currentState!.validate();
    _skipGoalValidation = false;
    if (!isValid) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final goalName = skipGoal ? null : _goalNameController.text.trim();
    final targetText = skipGoal ? '' : _targetController.text.trim();
    try {
      await context.read<AppController>().finishProfileSetup(
        displayName: _nameController.text,
        firstGoalName: goalName == null || goalName.isEmpty ? null : goalName,
        firstGoalTargetCentavos:
            targetText.isEmpty ? null : parseCentavos(targetText),
      );
    } on AccountRepositoryException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageTitleBar(title: 'Profile Setup'),
                    const SizedBox(height: 32),
                    const Center(child: BrandLockup(compact: true)),
                    const SizedBox(height: 20),
                    const Text(
                      'Personalize your savings journey.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 15),
                    ),
                    const SizedBox(height: 28),
                    LabeledTextField(
                      label: 'Display name',
                      controller: _nameController,
                      hint: 'How should we call you?',
                      textCapitalization: TextCapitalization.words,
                      validator: (value) => value == null || value.trim().length < 2
                          ? 'Enter a display name.'
                          : null,
                    ),
                    const SizedBox(height: 18),
                    LabeledTextField(
                      label: 'First goal (optional)',
                      controller: _goalNameController,
                      hint: 'e.g. New laptop',
                      textCapitalization: TextCapitalization.words,
                      validator: _validateGoalName,
                    ),
                    const SizedBox(height: 18),
                    LabeledTextField(
                      label: 'Target amount',
                      controller: _targetController,
                      hint: '0.00',
                      prefixText: '₱  ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      moneyInput: true,
                      validator: _validateTarget,
                    ),
                    FormError(message: _errorMessage),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      label: 'Continue',
                      isLoading: _isLoading,
                      onPressed: _finish,
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _isLoading ? null : () => _finish(skipGoal: true),
                      child: const Text(
                        'Skip for now',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
