import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/money_input.dart';

class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.prefixText,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.moneyInput = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? prefixText;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final bool moneyInput;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: AppColors.muted,
          fontFamily: 'monospace',
          fontSize: 12,
        ),
      ),
      const SizedBox(height: 8),
      if (moneyInput)
        MoneyTextFormField(
          controller: controller,
          validator: validator,
          decoration: InputDecoration(hintText: hint, prefixText: prefixText),
        )
      else
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          obscureText: obscureText,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          decoration: InputDecoration(hintText: hint, prefixText: prefixText),
        ),
    ],
  );
}

class MoneyTextFormField extends StatefulWidget {
  const MoneyTextFormField({
    super.key,
    required this.controller,
    required this.decoration,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final InputDecoration decoration;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  State<MoneyTextFormField> createState() => _MoneyTextFormFieldState();
}

class _MoneyTextFormFieldState extends State<MoneyTextFormField> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) normalizeMoneyController(widget.controller);
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    focusNode: _focusNode,
    validator: widget.validator,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: const [MoneyInputFormatter()],
    onChanged: widget.onChanged,
    decoration: widget.decoration,
  );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 52,
    child: FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.gold.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      child: isLoading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.ink,
              ),
            )
          : Text(label),
    ),
  );
}

class PageTitleBar extends StatelessWidget {
  const PageTitleBar({
    super.key,
    required this.title,
    this.onBack,
  });

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Stack(
      alignment: Alignment.center,
      children: [
        if (onBack != null)
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
              tooltip: 'Back',
            ),
          ),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
      ],
    ),
  );
}

class FormError extends StatelessWidget {
  const FormError({super.key, required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        message!,
        key: const Key('form-error'),
        style: const TextStyle(color: AppColors.danger, fontSize: 13),
        textAlign: TextAlign.center,
      ),
    );
  }
}
