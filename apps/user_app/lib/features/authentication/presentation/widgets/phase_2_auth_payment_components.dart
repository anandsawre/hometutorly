import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import 'home_tutorly_entry_components.dart';

/// Shared top bar with Raspberry Pink back button and centered Home Tutorly
/// horizontal logo lockup used across Phase 2 auth and checkout screens.
class Phase2BrandAppBar extends StatelessWidget {
  /// Creates a [Phase2BrandAppBar].
  const Phase2BrandAppBar({
    super.key,
    this.onBack,
    this.trailing,
  });

  /// Optional back action; hides back arrow when `null`.
  final VoidCallback? onBack;

  /// Optional trailing action widget.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: SizedBox(
        height: 54,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (onBack != null)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Back',
                  onPressed: onBack,
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ),
            const HomeTutorlyLogoLockup.horizontal(
              markSize: 48,
              fontSize: 20,
            ),
            if (trailing != null)
              Align(
                alignment: Alignment.centerRight,
                child: trailing,
              ),
          ],
        ),
      ),
    );
  }
}

/// Clean rounded icon-prefixed form field matching Reference Images 05 & 06.
class Phase2InputField extends StatefulWidget {
  /// Creates a [Phase2InputField].
  const Phase2InputField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.leadingIcon,
    super.key,
    this.keyboardType,
    this.validator,
    this.enabled = true,
    this.isPassword = false,
    this.prefixText,
    this.textInputAction,
  });

  /// Text controller backing the input.
  final TextEditingController controller;

  /// Compact field label shown above the text.
  final String label;

  /// Placeholder hint text.
  final String hintText;

  /// Tinted leading Material icon.
  final IconData leadingIcon;

  /// Optional keyboard type.
  final TextInputType? keyboardType;

  /// Optional validation callback.
  final FormFieldValidator<String>? validator;

  /// Disables input when `false`.
  final bool enabled;

  /// Renders obscure toggle eye icon when `true`.
  final bool isPassword;

  /// Optional inline prefix such as `+91`.
  final String? prefixText;

  /// Optional keyboard action button.
  final TextInputAction? textInputAction;

  @override
  State<Phase2InputField> createState() => _Phase2InputFieldState();
}

class _Phase2InputFieldState extends State<Phase2InputField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      keyboardType: widget.keyboardType,
      obscureText: widget.isPassword && _obscured,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      style: AppTypography.bodyMedium.copyWith(
        color: AppColors.navy,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: AppTypography.labelMedium.copyWith(
          color: AppColors.navy,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: widget.hintText,
        hintStyle: AppTypography.bodyMedium.copyWith(
          color: const Color(0xFF94A3B8),
        ),
        prefixText: widget.prefixText,
        prefixStyle: AppTypography.bodyMedium.copyWith(
          color: AppColors.navy,
          fontWeight: FontWeight.w700,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        prefixIcon: Icon(
          widget.leadingIcon,
          color: AppColors.primary,
          size: 21,
        ),
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _obscured ? 'Show password' : 'Hide password',
                onPressed: widget.enabled
                    ? () => setState(() => _obscured = !_obscured)
                    : null,
                icon: Icon(
                  _obscured
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: const Color(0xFF64748B),
                  size: 21,
                ),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDC2626)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
        ),
      ),
    );
  }
}

/// Vector wallet + card stack + lock shield illustration matching Reference 07.
class CheckoutSecurityIllustration extends StatelessWidget {
  /// Creates a [CheckoutSecurityIllustration].
  const CheckoutSecurityIllustration({super.key, this.size = 104});

  /// Square bounding size.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.92,
      child: CustomPaint(painter: _CheckoutIllustrationPainter()),
    );
  }
}

class _CheckoutIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft blush blob behind wallet.
    canvas.drawCircle(
      Offset(w * 0.48, h * 0.54),
      w * 0.40,
      Paint()..color = const Color(0xFFFFE6F0),
    );

    // Back tilted light-pink card.
    canvas
      ..save()
      ..translate(w * 0.46, h * 0.36)
      ..rotate(-0.34);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.52, height: h * 0.34),
        Radius.circular(w * 0.06),
      ),
      Paint()..color = const Color(0xFFF6A3C2),
    );
    canvas.restore();

    // Tilted amber card.
    canvas
      ..save()
      ..translate(w * 0.56, h * 0.40)
      ..rotate(-0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.50, height: h * 0.32),
        Radius.circular(w * 0.06),
      ),
      Paint()..color = AppColors.accent,
    );
    canvas.restore();

    // Foreground Raspberry Pink wallet body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.39, w * 0.58, h * 0.44),
        Radius.circular(w * 0.09),
      ),
      Paint()
        ..color = AppColors.primary
        ..isAntiAlias = true,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.39, w * 0.58, h * 0.14),
        Radius.circular(w * 0.07),
      ),
      Paint()..color = const Color(0xFFFF3681).withValues(alpha: 0.42),
    );

    // Crisp white shield with pink padlock on bottom-right.
    final sx = w * 0.69;
    final sy = h * 0.66;
    final shieldOuter = Path()
      ..moveTo(sx, sy - h * 0.24)
      ..lineTo(sx + w * 0.20, sy - h * 0.16)
      ..cubicTo(
        sx + w * 0.20,
        sy + h * 0.06,
        sx + w * 0.12,
        sy + h * 0.19,
        sx,
        sy + h * 0.26,
      )
      ..cubicTo(
        sx - w * 0.12,
        sy + h * 0.19,
        sx - w * 0.20,
        sy + h * 0.06,
        sx - w * 0.20,
        sy - h * 0.16,
      )
      ..close();
    canvas.drawPath(
      shieldOuter,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );

    final shieldInner = Path()
      ..moveTo(sx, sy - h * 0.19)
      ..lineTo(sx + w * 0.155, sy - h * 0.125)
      ..cubicTo(
        sx + w * 0.155,
        sy + h * 0.04,
        sx + w * 0.09,
        sy + h * 0.14,
        sx,
        sy + h * 0.20,
      )
      ..cubicTo(
        sx - w * 0.09,
        sy + h * 0.14,
        sx - w * 0.155,
        sy + h * 0.04,
        sx - w * 0.155,
        sy - h * 0.125,
      )
      ..close();
    canvas.drawPath(shieldInner, Paint()..color = AppColors.primary);

    // Mini white padlock inside shield.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(sx, sy + h * 0.03),
          width: w * 0.13,
          height: h * 0.12,
        ),
        Radius.circular(w * 0.025),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(sx, sy - h * 0.03),
        width: w * 0.08,
        height: h * 0.09,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawCircle(
      Offset(sx, sy + h * 0.03),
      w * 0.017,
      Paint()..color = AppColors.primary,
    );

    // Sparkle rays top-right.
    final ray = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(w * 0.72, h * 0.19),
        Offset(w * 0.78, h * 0.08),
        ray,
      )
      ..drawLine(
        Offset(w * 0.80, h * 0.25),
        Offset(w * 0.90, h * 0.17),
        ray,
      )
      ..drawLine(
        Offset(w * 0.83, h * 0.34),
        Offset(w * 0.93, h * 0.31),
        ray,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Celebratory green scalloped checkmark seal matching Reference Image 08.
class PaymentSuccessSeal extends StatelessWidget {
  /// Creates a [PaymentSuccessSeal].
  const PaymentSuccessSeal({super.key, this.size = 112});

  /// Seal diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.9,
      height: size * 1.15,
      child: CustomPaint(painter: _SuccessSealPainter()),
    );
  }
}

class _SuccessSealPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerR = size.height * 0.44;
    final innerR = outerR * 0.88;
    const lobes = 10;

    final path = Path();
    for (var i = 0; i <= lobes * 2; i++) {
      final angle = (i * math.pi) / lobes - math.pi / 2;
      final r = i.isEven ? outerR : innerR;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    // Soft green halo.
    canvas.drawCircle(
      Offset(cx, cy),
      outerR * 1.06,
      Paint()..color = const Color(0xFF22C55E).withValues(alpha: 0.14),
    );

    canvas.drawPath(
      path,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.35),
          colors: [
            Color(0xFF4ADE80),
            Color(0xFF16A34A),
            Color(0xFF15803D),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(cx, cy), radius: outerR),
        ),
    );

    // Crisp white checkmark.
    final check = Path()
      ..moveTo(cx - outerR * 0.34, cy + outerR * 0.02)
      ..lineTo(cx - outerR * 0.08, cy + outerR * 0.28)
      ..lineTo(cx + outerR * 0.36, cy - outerR * 0.22);
    canvas.drawPath(
      check,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerR * 0.18
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Confetti ticks left & right matching Reference 08.
    void tick(double x1, double y1, double x2, double y2, Color color) {
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = color
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }

    tick(
      cx - outerR * 1.65,
      cy - outerR * 0.42,
      cx - outerR * 1.32,
      cy - outerR * 0.24,
      AppColors.accent,
    );
    tick(
      cx - outerR * 1.72,
      cy + outerR * 0.02,
      cx - outerR * 1.35,
      cy - outerR * 0.02,
      const Color(0xFF16A34A),
    );
    tick(
      cx - outerR * 1.56,
      cy + outerR * 0.45,
      cx - outerR * 1.25,
      cy + outerR * 0.28,
      AppColors.primary,
    );

    tick(
      cx + outerR * 1.32,
      cy - outerR * 0.24,
      cx + outerR * 1.65,
      cy - outerR * 0.42,
      AppColors.accent,
    );
    tick(
      cx + outerR * 1.35,
      cy - outerR * 0.02,
      cx + outerR * 1.72,
      cy + outerR * 0.02,
      AppColors.primary,
    );
    tick(
      cx + outerR * 1.25,
      cy + outerR * 0.28,
      cx + outerR * 1.56,
      cy + outerR * 0.45,
      const Color(0xFF16A34A),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
