import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_repository.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_controls.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final account = context.read<AppController>().account!;
    _nameController.text = account.displayName;
    _usernameController.text = account.username;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await context.read<AppController>().updateProfile(
        displayName: _nameController.text,
        username: _usernameController.text,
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
                    title: 'Edit Profile',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Manage your SaveQuest profile.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  LabeledTextField(
                    label: 'Full name',
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) => value == null || value.trim().length < 2
                        ? 'Enter a name with at least 2 characters.'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  LabeledTextField(
                    label: 'Username',
                    controller: _usernameController,
                    validator: (value) {
                      if (value == null ||
                          !RegExp(r'^[a-zA-Z0-9_]{3,20}$')
                              .hasMatch(value.trim())) {
                        return 'Use 3–20 letters, numbers, or underscores.';
                      }
                      return null;
                    },
                  ),
                  FormError(message: _errorMessage),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: 'Save Changes',
                    isLoading: _isLoading,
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
