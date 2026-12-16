import 'package:flutter/material.dart';

import '../extensions/app_theme_extension.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

/// Standard labeled text input field for Home Tutorly forms.
class AppTextField extends StatelessWidget {
  /// Creates an [AppTextField].
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.errorText,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.enabled = true,
    this.maxLines = 1,
  });

  /// Optional text editing controller.
  final TextEditingController? controller;

  /// Optional focus node for managing input focus.
  final FocusNode? focusNode;

  /// Optional field label displayed above the input.
  final String? label;

  /// Placeholder hint text.
  final String? hintText;

  /// Optional standalone error message displayed below the input.
  final String? errorText;

  /// Form validation callback.
  final FormFieldValidator<String>? validator;

  /// Whether input characters are obscured (e.g. passwords).
  final bool obscureText;

  /// Keyboard input type.
  final TextInputType? keyboardType;

  /// Optional leading icon.
  final Widget? prefixIcon;

  /// Optional trailing icon or action.
  final Widget? suffixIcon;

  /// Called when the input value changes.
  final ValueChanged<String>? onChanged;

  /// Whether the field accepts input.
  final bool enabled;

  /// Maximum number of lines.
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppTypography.labelLarge.copyWith(
              color: themeExt.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          validator: validator,
          obscureText: obscureText,
          keyboardType: keyboardType,
          onChanged: onChanged,
          enabled: enabled,
          maxLines: maxLines,
          style: AppTypography.bodyMedium.copyWith(color: themeExt.textPrimary),
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: themeExt.textTertiary,
            ),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}

/// Password input field with an accessible visibility toggle.
class AppPasswordField extends StatefulWidget {
  /// Creates an [AppPasswordField].
  const AppPasswordField({
    super.key,
    this.controller,
    this.label = 'Password',
    this.hintText = 'Enter your password',
    this.validator,
    this.onChanged,
    this.enabled = true,
  });

  /// Optional text editing controller.
  final TextEditingController? controller;

  /// Field label displayed above the input.
  final String? label;

  /// Placeholder hint text.
  final String? hintText;

  /// Form validation callback.
  final FormFieldValidator<String>? validator;

  /// Called when the input value changes.
  final ValueChanged<String>? onChanged;

  /// Whether the field accepts input.
  final bool enabled;

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: widget.controller,
      label: widget.label,
      hintText: widget.hintText,
      validator: widget.validator,
      obscureText: _obscure,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        tooltip: _obscure ? 'Show password' : 'Hide password',
        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    );
  }
}

/// Standard labeled dropdown selector for Home Tutorly forms.
class AppDropdown<T> extends StatelessWidget {
  /// Creates an [AppDropdown].
  const AppDropdown({
    required this.items,
    required this.onChanged,
    super.key,
    this.value,
    this.label,
    this.hintText,
    this.validator,
  });

  /// Available dropdown items.
  final List<DropdownMenuItem<T>> items;

  /// Callback invoked when the selected value changes.
  final ValueChanged<T?>? onChanged;

  /// Currently selected value.
  final T? value;

  /// Optional field label displayed above the dropdown.
  final String? label;

  /// Optional placeholder hint text.
  final String? hintText;

  /// Optional form validator.
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppTypography.labelLarge.copyWith(
              color: themeExt.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          style: AppTypography.bodyMedium.copyWith(color: themeExt.textPrimary),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: themeExt.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
