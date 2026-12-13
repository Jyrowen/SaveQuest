import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_controls.dart';
import '../widgets/brand_mark.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await context.read<AppController>().register(
        displayName: _nameController.text,
        username: _usernameController.text,
        password: _passwordController.text,
      );
      if (mounted) Navigator.of(context).pop();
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
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 48,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_ios_new,
                              size: 18,
                            ),
                            tooltip: 'Back',
                          ),
                        ),
                      ),
                      Text(
                        'Create Account',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 18),
                      const Center(child: BrandLockup(compact: true)),
                      const SizedBox(height: 20),
                      const Text(
                        'Start turning your savings into wins.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 15),
                      ),
                      const SizedBox(height: 30),
                      LabeledTextField(
                        label: 'Full name',
                        controller: _nameController,
                        hint: 'Your name',
                        textCapitalization: TextCapitalization.words,
                        validator: (value) => (value == null || value.trim().length < 2)
                            ? 'Enter your name (at least 2 characters).'
                            : null,
                      ),
                      const SizedBox(height: 18),
                      LabeledTextField(
                        label: 'Username',
                        controller: _usernameController,
                        hint: 'Choose a username',
                        validator: _validateUsername,
                      ),
                      const SizedBox(height: 18),
                      LabeledTextField(
                        label: 'Password',
                        controller: _passwordController,
                        hint: 'Create a password',
                        obscureText: true,
                        validator: (value) => (value == null || value.length < 8)
                            ? 'Use at least 8 characters.'
                            : null,
                      ),
                      const SizedBox(height: 18),
                      LabeledTextField(
                        label: 'Confirm password',
                        controller: _confirmController,
                        hint: 'Enter it again',
                        obscureText: true,
                        validator: (value) => value != _passwordController.text
                            ? 'Passwords do not match.'
                            : null,
                      ),
                      FormError(message: _errorMessage),
                      const SizedBox(height: 22),
                      PrimaryButton(
                        label: 'Sign Up',
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  String? _validateUsername(String? value) {
    if (value == null ||
        !RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(value.trim())) {
      return 'Use 3–20 letters, numbers, or underscores.';
    }
    return null;
  }
}
