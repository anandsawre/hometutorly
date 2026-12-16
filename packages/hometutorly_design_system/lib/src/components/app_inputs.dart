import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_layout_tokens.dart';
import '../tokens/app_typography.dart';

/// Standard labeled text input field for Home Tutorly forms.
class AppTextField extends StatelessWidget {
  /// Creates an [AppTextField].
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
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

  /// Optional field label displayed above the input.
  final String? label;

  /// Placeholder hint text.
  final String? hintText;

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        TextFormField(
          controller: controller,
          validator: validator,
          obscureText: obscureText,
          keyboardType: keyboardType,
          onChanged: onChanged,
          enabled: enabled,
          maxLines: maxLines,
          style: AppTypography.bodyMedium,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: AppColors.textTertiary,
            ),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
          ),
        ),
      ],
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          style: AppTypography.bodyMedium,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
