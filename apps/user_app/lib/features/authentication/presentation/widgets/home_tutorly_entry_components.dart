import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

/// Scalable vector logo mark matching the Home Tutorly house, window,
/// graduation cap, and open book brand identity.
class HomeTutorlyLogoMark extends StatelessWidget {
  /// Creates a [HomeTutorlyLogoMark].
  const HomeTutorlyLogoMark({
    super.key,
    this.size = 76,
  });

  /// Square visual bounding size in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Home Tutorly logo',
      image: true,
      child: SizedBox(
        width: size,
        height: size * 0.88,
        child: CustomPaint(
          painter: _HomeTutorlyLogoPainter(),
        ),
      ),
    );
  }
}

class _HomeTutorlyLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final pinkPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final pinkStroke = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.082
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final navyPaint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // House walls (open at bottom for the open book).
    final wallPath = Path()
      ..moveTo(w * 0.145, h * 0.36)
      ..lineTo(w * 0.145, h * 0.82)
      ..lineTo(w * 0.255, h * 0.82);
    canvas.drawPath(
      wallPath,
      pinkStroke..strokeWidth = w * 0.072,
    );

    final rightWallPath = Path()
      ..moveTo(w * 0.855, h * 0.36)
      ..lineTo(w * 0.855, h * 0.82)
      ..lineTo(w * 0.745, h * 0.82);
    canvas.drawPath(
      rightWallPath,
      pinkStroke..strokeWidth = w * 0.072,
    );

    // Pitched roof eaves.
    final roofPath = Path()
      ..moveTo(w * 0.055, h * 0.42)
      ..lineTo(w * 0.50, h * 0.075)
      ..lineTo(w * 0.945, h * 0.42);
    canvas.drawPath(
      roofPath,
      pinkStroke..strokeWidth = w * 0.09,
    );

    // 2x2 centered house window.
    final winSize = w * 0.058;
    final winGap = w * 0.022;
    final winLeft = w * 0.50 - winSize - winGap / 2;
    final winTop = h * 0.285;
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 2; col++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              winLeft + col * (winSize + winGap),
              winTop + row * (winSize + winGap),
              winSize,
              winSize,
            ),
            Radius.circular(w * 0.01),
          ),
          pinkPaint,
        );
      }
    }

    // Graduation cap diamond top (Navy Blue).
    final capTop = Path()
      ..moveTo(w * 0.50, h * 0.445)
      ..lineTo(w * 0.76, h * 0.565)
      ..lineTo(w * 0.50, h * 0.675)
      ..lineTo(w * 0.24, h * 0.565)
      ..close();
    canvas.drawPath(capTop, navyPaint);

    // Graduation cap base band (Navy Blue).
    final capBase = Path()
      ..moveTo(w * 0.34, h * 0.638)
      ..lineTo(w * 0.50, h * 0.708)
      ..lineTo(w * 0.66, h * 0.638)
      ..lineTo(w * 0.66, h * 0.735)
      ..quadraticBezierTo(w * 0.50, h * 0.805, w * 0.34, h * 0.735)
      ..close();
    canvas.drawPath(capBase, navyPaint);

    // Subtle light highlight curve separating cap top and band.
    final capHighlight = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.016
      ..strokeCap = StrokeCap.round;
    final highlightPath = Path()
      ..moveTo(w * 0.33, h * 0.618)
      ..lineTo(w * 0.50, h * 0.692)
      ..lineTo(w * 0.67, h * 0.618);
    canvas.drawPath(highlightPath, capHighlight);

    // Tassel cord and tip on the right side.
    final tasselLine = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.71, h * 0.595),
      Offset(w * 0.71, h * 0.73),
      tasselLine,
    );
    canvas.drawCircle(
      Offset(w * 0.71, h * 0.742),
      w * 0.024,
      navyPaint,
    );

    // Open book — lower Navy Blue hard cover ribbon.
    final leftCover = Path()
      ..moveTo(w * 0.085, h * 0.945)
      ..quadraticBezierTo(w * 0.30, h * 0.84, w * 0.495, h * 0.92)
      ..lineTo(w * 0.485, h * 0.97)
      ..quadraticBezierTo(w * 0.29, h * 0.90, w * 0.07, h * 0.98)
      ..close();
    canvas.drawPath(leftCover, navyPaint);

    final rightCover = Path()
      ..moveTo(w * 0.915, h * 0.945)
      ..quadraticBezierTo(w * 0.70, h * 0.84, w * 0.505, h * 0.92)
      ..lineTo(w * 0.515, h * 0.97)
      ..quadraticBezierTo(w * 0.71, h * 0.90, w * 0.93, h * 0.98)
      ..close();
    canvas.drawPath(rightCover, navyPaint);

    // Open book — upper Raspberry Pink curving pages (layered).
    final leftPageTop = Path()
      ..moveTo(w * 0.145, h * 0.815)
      ..quadraticBezierTo(w * 0.33, h * 0.74, w * 0.49, h * 0.88)
      ..lineTo(w * 0.49, h * 0.92)
      ..quadraticBezierTo(w * 0.32, h * 0.79, w * 0.12, h * 0.865)
      ..close();
    canvas.drawPath(leftPageTop, pinkPaint);

    final leftPageMid = Path()
      ..moveTo(w * 0.115, h * 0.88)
      ..quadraticBezierTo(w * 0.31, h * 0.795, w * 0.49, h * 0.91)
      ..lineTo(w * 0.49, h * 0.945)
      ..quadraticBezierTo(w * 0.30, h * 0.84, w * 0.09, h * 0.925)
      ..close();
    canvas.drawPath(leftPageMid, pinkPaint);

    final rightPageTop = Path()
      ..moveTo(w * 0.855, h * 0.815)
      ..quadraticBezierTo(w * 0.67, h * 0.74, w * 0.51, h * 0.88)
      ..lineTo(w * 0.51, h * 0.92)
      ..quadraticBezierTo(w * 0.68, h * 0.79, w * 0.88, h * 0.865)
      ..close();
    canvas.drawPath(rightPageTop, pinkPaint);

    final rightPageMid = Path()
      ..moveTo(w * 0.885, h * 0.88)
      ..quadraticBezierTo(w * 0.69, h * 0.795, w * 0.51, h * 0.91)
      ..lineTo(w * 0.51, h * 0.945)
      ..quadraticBezierTo(w * 0.70, h * 0.84, w * 0.91, h * 0.925)
      ..close();
    canvas.drawPath(rightPageMid, pinkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brand lockup combining [HomeTutorlyLogoMark] with dual-color wordmark.
class HomeTutorlyLogoLockup extends StatelessWidget {
  /// Creates a stacked vertical lockup for the Splash / Brand Intro screen.
  const HomeTutorlyLogoLockup.stacked({
    super.key,
    this.markSize = 112,
    this.fontSize = 38,
  }) : _isStacked = true;

  /// Creates a compact horizontal lockup for Onboarding & Role Selection bars.
  const HomeTutorlyLogoLockup.horizontal({
    super.key,
    this.markSize = 54,
    this.fontSize = 23,
  }) : _isStacked = false;

  final bool _isStacked;

  /// Logo mark bounding width.
  final double markSize;

  /// Wordmark font size in logical pixels.
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (_isStacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HomeTutorlyLogoMark(size: markSize),
          const SizedBox(height: AppSpacing.xs),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: AppTypography.displayLarge.copyWith(
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -0.9,
              ),
              children: const [
                TextSpan(
                  text: 'Home ',
                  style: TextStyle(color: AppColors.navy),
                ),
                TextSpan(
                  text: 'Tutorly',
                  style: TextStyle(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HomeTutorlyLogoMark(size: markSize),
        const SizedBox(width: AppSpacing.xs + 2),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Home',
              style: AppTypography.titleLarge.copyWith(
                color: AppColors.navy,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                height: 0.96,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'Tutorly',
              style: AppTypography.titleLarge.copyWith(
                color: AppColors.primary,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                height: 0.98,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Delicate tapered Raspberry Pink curved swoosh underline.
class HomeTutorlySwooshUnderline extends StatelessWidget {
  /// Creates a [HomeTutorlySwooshUnderline].
  const HomeTutorlySwooshUnderline({
    super.key,
    this.width = 116,
    this.height = 10,
  });

  /// Horizontal width of the swoosh.
  final double width;

  /// Vertical height of the swoosh.
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SwooshUnderlinePainter(),
      ),
    );
  }
}

class _SwooshUnderlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFE30B5D),
          Color(0xFFF04A88),
          Color(0xFFF8A5C5),
        ],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path()
      ..moveTo(0, h * 0.85)
      ..quadraticBezierTo(w * 0.48, -h * 0.2, w, h * 0.16)
      ..quadraticBezierTo(w * 0.50, h * 0.24, 0, h * 0.98)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Multi-layered soft pink upper background wave decor used on entry screens.
class EntryTopWaveBackdrop extends StatelessWidget {
  /// Creates an [EntryTopWaveBackdrop].
  const EntryTopWaveBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _TopWavePainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _TopWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final softWave = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.08)
      ..cubicTo(w * 0.72, h * 0.14, w * 0.34, h * 0.02, 0, h * 0.19)
      ..close();
    canvas.drawPath(
      softWave,
      Paint()..color = const Color(0xFFFFEBF3).withValues(alpha: 0.78),
    );

    final leftWash = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.54, 0)
      ..cubicTo(w * 0.36, h * 0.07, w * 0.16, h * 0.09, 0, h * 0.14)
      ..close();
    canvas.drawPath(
      leftWash,
      Paint()..color = const Color(0xFFFFD8E8).withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Subtle translucent pink corner waves anchored at the bottom of Onboarding
/// and Role Selection screens.
class EntryBottomCornerWave extends StatelessWidget {
  /// Creates an [EntryBottomCornerWave].
  const EntryBottomCornerWave({super.key, this.height = 96});

  /// Height of the bottom wave layer.
  final double height;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _BottomCornerWavePainter()),
      ),
    );
  }
}

class _BottomCornerWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final leftWave = Path()
      ..moveTo(0, h * 0.24)
      ..cubicTo(w * 0.22, h * 0.58, w * 0.52, h * 0.86, w * 0.82, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      leftWave,
      Paint()..color = const Color(0xFFFFD8E8).withValues(alpha: 0.52),
    );

    final rightWave = Path()
      ..moveTo(w, h * 0.12)
      ..cubicTo(w * 0.74, h * 0.48, w * 0.48, h * 0.84, w * 0.18, h)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      rightWave,
      Paint()..color = const Color(0xFFFBBAD5).withValues(alpha: 0.36),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sweeping layered Raspberry Pink wave anchored to the bottom of the Splash
/// Screen, framing feature highlights and indicator dots.
class SplashBottomWaveContainer extends StatelessWidget {
  /// Creates a [SplashBottomWaveContainer].
  const SplashBottomWaveContainer({
    required this.child,
    super.key,
  });

  /// Foreground content rendered inside the Raspberry Pink wave.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _SplashWavePainter(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 46),
          child: child,
        ),
      ],
    );
  }
}

class _SplashWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back soft pink wave crest.
    final crestBack = Path()
      ..moveTo(0, 14)
      ..cubicTo(w * 0.22, -6, w * 0.46, 36, w * 0.72, 22)
      ..cubicTo(w * 0.86, 15, w * 0.95, 6, w, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(crestBack, Paint()..color = const Color(0xFFFA4A89));

    // Mid accent pink highlight wave.
    final crestMid = Path()
      ..moveTo(0, 28)
      ..cubicTo(w * 0.18, 2, w * 0.42, 42, w * 0.70, 28)
      ..cubicTo(w * 0.84, 21, w * 0.93, 12, w, 2)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(crestMid, Paint()..color = const Color(0xFFF01E6E));

    // Primary solid Raspberry Pink foreground wave.
    final mainWave = Path()
      ..moveTo(0, 38)
      ..cubicTo(w * 0.18, 8, w * 0.44, 48, w * 0.72, 34)
      ..cubicTo(w * 0.85, 28, w * 0.94, 18, w, 10)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(mainWave, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Soft organic pastel blob rendered behind portraits and photos.
class OrganicBlobShape extends StatelessWidget {
  /// Creates an [OrganicBlobShape].
  const OrganicBlobShape({
    required this.color,
    super.key,
    this.mirror = false,
  });

  /// Fill color of the organic blob.
  final Color color;

  /// Horizontally mirrors the contour when true.
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _OrganicBlobPainter(color: color, mirror: mirror),
    );
  }
}

class _OrganicBlobPainter extends CustomPainter {
  const _OrganicBlobPainter({required this.color, required this.mirror});

  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (mirror) {
      canvas
        ..save()
        ..translate(w, 0)
        ..scale(-1, 1);
    }

    final path = Path()
      ..moveTo(w * 0.22, h * 0.16)
      ..cubicTo(w * 0.45, h * 0.02, w * 0.84, h * 0.06, w * 0.92, h * 0.34)
      ..cubicTo(w * 1.00, h * 0.62, w * 0.86, h * 0.90, w * 0.56, h * 0.94)
      ..cubicTo(w * 0.24, h * 0.98, w * 0.04, h * 0.82, w * 0.06, h * 0.50)
      ..cubicTo(w * 0.07, h * 0.30, w * 0.10, h * 0.24, w * 0.22, h * 0.16)
      ..close();

    canvas.drawPath(path, Paint()..color = color);

    if (mirror) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _OrganicBlobPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.mirror != mirror;
}

/// Floating verified shield-check badge with sparkle ticks matching Reference 3.
class SafetyShieldBadge extends StatelessWidget {
  /// Creates a [SafetyShieldBadge].
  const SafetyShieldBadge({super.key, this.size = 76});

  /// Approximate diameter/width of the shield container.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 12,
      height: size + 28,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size * 1.08,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(size * 0.3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1EE30B5D),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
                BoxShadow(
                  color: Color(0x0D102747),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: CustomPaint(
              painter: _ShieldCheckPainter(),
            ),
          ),
          Positioned(
            bottom: 0,
            child: CustomPaint(
              size: const Size(24, 18),
              painter: _SparkleTicksPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldCheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shieldPath = Path()
      ..moveTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.80, h * 0.25)
      ..cubicTo(w * 0.80, h * 0.56, w * 0.69, h * 0.76, w * 0.50, h * 0.86)
      ..cubicTo(w * 0.31, h * 0.76, w * 0.20, h * 0.56, w * 0.20, h * 0.25)
      ..close();

    canvas.drawPath(shieldPath, Paint()..color = AppColors.primary);

    final innerOutline = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final innerPath = Path()
      ..moveTo(w * 0.50, h * 0.21)
      ..lineTo(w * 0.73, h * 0.295)
      ..cubicTo(w * 0.73, h * 0.54, w * 0.64, h * 0.70, w * 0.50, h * 0.785)
      ..cubicTo(w * 0.36, h * 0.70, w * 0.27, h * 0.54, w * 0.27, h * 0.295)
      ..close();
    canvas.drawPath(innerPath, innerOutline);

    final checkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.082
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final check = Path()
      ..moveTo(w * 0.37, h * 0.50)
      ..lineTo(w * 0.465, h * 0.595)
      ..lineTo(w * 0.64, h * 0.415);
    canvas.drawPath(check, checkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SparkleTicksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(size.width * 0.22, size.height * 0.85),
        Offset(size.width * 0.42, size.height * 0.10),
        p,
      )
      ..drawLine(
        Offset(size.width * 0.62, size.height * 0.88),
        Offset(size.width * 0.88, size.height * 0.35),
        p,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Three-dot onboarding page indicator supporting light and dark surfaces.
class OnboardingPageDots extends StatelessWidget {
  /// Creates an [OnboardingPageDots].
  const OnboardingPageDots({
    required this.activeIndex,
    super.key,
    this.count = 3,
    this.onDarkBackground = false,
  });

  /// Zero-based active dot index.
  final int activeIndex;

  /// Total indicator dot count.
  final int count;

  /// Renders white translucent dots when placed on the Raspberry Pink wave.
  final bool onDarkBackground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${activeIndex + 1} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(count, (index) {
          final isActive = index == activeIndex;
          final activeColor =
              onDarkBackground ? Colors.white : AppColors.primary;
          final inactiveColor = onDarkBackground
              ? Colors.white.withValues(alpha: 0.48)
              : AppColors.indicatorInactive;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            width: isActive ? 10 : 9,
            height: isActive ? 10 : 9,
            decoration: BoxDecoration(
              color: isActive ? activeColor : inactiveColor,
              shape: BoxShape.circle,
            ),
          );
        }),
      ),
    );
  }
}

/// Rounded pill primary CTA button (`Next →` / `Continue →`) matching the
/// Phase 1 reference design system.
class EntryPillButton extends StatelessWidget {
  /// Creates an [EntryPillButton].
  const EntryPillButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.trailingIcon = Icons.arrow_forward_rounded,
  });

  /// Button label text.
  final String label;

  /// Callback invoked on press.
  final VoidCallback? onPressed;

  /// Optional trailing arrow icon.
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.full),
        boxShadow: onPressed == null
            ? const <BoxShadow>[]
            : const [
                BoxShadow(
                  color: Color(0x40E30B5D),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
      ),
      child: Material(
        color:
            onPressed == null ? AppColors.indicatorInactive : AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.full),
          onTap: onPressed,
            child: Container(
              height: 54,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: AppTypography.titleMedium.copyWith(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        trailingIcon,
                        color: Colors.white,
                        size: 21,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ),
      ),
    );
  }
}

/// Tinted squircle icon tile with label used for Onboarding feature strips.
class EntryFeatureColumn extends StatelessWidget {
  /// Creates an [EntryFeatureColumn].
  const EntryFeatureColumn({
    required this.icon,
    required this.label,
    super.key,
  });

  /// Feature icon glyph.
  final IconData icon;

  /// Concise two-line label displayed beneath the icon.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: AppColors.primary,
            size: 24,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.labelMedium.copyWith(
            color: AppColors.navy,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            height: 1.24,
          ),
        ),
      ],
    );
  }
}

/// Thin vertical divider separating adjacent feature columns.
class EntryVerticalDivider extends StatelessWidget {
  /// Creates an [EntryVerticalDivider].
  const EntryVerticalDivider({
    super.key,
    this.height = 54,
    this.color = const Color(0xFFE4E8EF),
  });

  /// Divider line height.
  final double height;

  /// Divider stroke color.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: height,
      color: color,
    );
  }
}

/// Soft vertical fade gradient transitioning photography smoothly into pure white.
class PhotoBottomFadeMask extends StatelessWidget {
  /// Creates a [PhotoBottomFadeMask].
  const PhotoBottomFadeMask({
    required this.child,
    super.key,
    this.topFade = false,
    this.bottomFadeHeight = 0.22,
  });

  /// Image widget wrapped by the fade overlay.
  final Widget child;

  /// Applies a gentle top white wash for seamless logo-area blending.
  final bool topFade;

  /// Fraction (0..1) of the bottom edge that fades smoothly to white.
  final double bottomFadeHeight;

  @override
  Widget build(BuildContext context) {
    final safeStop = math.max(0.0, 1.0 - bottomFadeHeight);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        if (topFade)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 44,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white,
                      Color(0x00FFFFFF),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [safeStop, 1.0],
                  colors: const [
                    Color(0x00FFFFFF),
                    Colors.white,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
