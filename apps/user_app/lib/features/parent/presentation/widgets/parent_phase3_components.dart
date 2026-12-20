import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

/// Rounded pastel quick-action tile matching Reference Image 09.
class Phase3QuickActionTile extends StatelessWidget {
  /// Creates a [Phase3QuickActionTile].
  const Phase3QuickActionTile({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
    super.key,
  });

  /// Material icon displayed inside the tile.
  final IconData icon;

  /// Concise 1–2 line label.
  final String label;

  /// Soft tinted tile background color.
  final Color backgroundColor;

  /// Icon foreground color.
  final Color iconColor;

  /// Tap callback.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.md - 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact activity metric tile matching Reference Image 09 ("Your Activity").
class Phase3ActivityTile extends StatelessWidget {
  /// Creates a [Phase3ActivityTile].
  const Phase3ActivityTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
    super.key,
  });

  /// Category icon.
  final IconData icon;

  /// Real server-backed metric value string.
  final String value;

  /// Short metric label.
  final String label;

  /// Pastel background tint.
  final Color backgroundColor;

  /// Accent icon tint.
  final Color iconColor;

  /// Tap callback.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.sm + 4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(height: 6),
              Text(
                value,
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: const Color(0xFF475569),
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editorial section heading with optional "View All →" action matching Refs 09–13.
class Phase3SectionHeading extends StatelessWidget {
  /// Creates a [Phase3SectionHeading].
  const Phase3SectionHeading({
    required this.title,
    super.key,
    this.actionLabel,
    this.onAction,
  });

  /// Bold Navy heading text.
  final String title;

  /// Optional trailing link label.
  final String? actionLabel;

  /// Optional trailing link callback.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton.icon(
            onPressed: onAction,
            iconAlignment: IconAlignment.end,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 16),
            label: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// Rounded white pill search bar with trailing filter button matching Refs 09 & 13.
class Phase3PillSearchField extends StatelessWidget {
  /// Creates a [Phase3PillSearchField].
  const Phase3PillSearchField({
    required this.controller,
    required this.hintText,
    super.key,
    this.onSubmitted,
    this.onChanged,
    this.onFilterTap,
  });

  /// Text controller backing the field.
  final TextEditingController controller;

  /// Placeholder hint text.
  final String hintText;

  /// Optional submit callback.
  final ValueChanged<String>? onSubmitted;

  /// Optional change callback.
  final ValueChanged<String>? onChanged;

  /// Optional trailing filter action callback.
  final VoidCallback? onFilterTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFECEFF4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onSubmitted: onSubmitted,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTypography.bodyMedium.copyWith(color: AppColors.navy),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTypography.bodySmall.copyWith(
            color: const Color(0xFF94A3B8),
            fontSize: 13.5,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.primary,
            size: 22,
          ),
          suffixIcon: onFilterTap != null
              ? IconButton(
                  tooltip: 'Filter tutors',
                  onPressed: onFilterTap,
                  icon: const Icon(
                    Icons.tune_rounded,
                    color: AppColors.primary,
                    size: 21,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// Square rounded tutor photo/monogram badge with optional green "Verified" pill
/// matching Reference Images 09–13.
class Phase3TutorAvatar extends StatelessWidget {
  /// Creates a [Phase3TutorAvatar].
  const Phase3TutorAvatar({
    required this.name,
    super.key,
    this.size = 76,
    this.verified = false,
    this.showCornerCheck = false,
  });

  /// Display name used to derive fallback initials.
  final String name;

  /// Bounding square size.
  final double size;

  /// Shows a crisp green Verified pill along the bottom edge.
  final bool verified;

  /// Shows a compact green check dot on the bottom-right corner.
  final bool showCornerCheck;

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'T';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + (verified ? 8 : 0),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFEEF4),
                  Color(0xFFE0ECFF),
                ],
              ),
              border: Border.all(color: const Color(0xFFF3E4EA)),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials,
              style: AppTypography.titleLarge.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.31,
              ),
            ),
          ),
          if (verified)
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 11,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'Verified',
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 9.5,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (showCornerCheck)
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.8),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Decorative lightweight map preview used on the Location step of the
/// Requirement Wizard without requiring a live Maps API key.
class Phase3LocationMapPreview extends StatelessWidget {
  /// Creates a [Phase3LocationMapPreview].
  const Phase3LocationMapPreview({
    required this.label,
    required this.radiusKm,
    super.key,
  });

  /// Selected city / locality label.
  final String label;

  /// Selected search radius in kilometers (visualized gently).
  final int radiusKm;

  @override
  Widget build(BuildContext context) {
    final normalizedRadius = ((radiusKm.clamp(2, 20) - 2) / 18) * 34 + 34;

    return Container(
      height: 148,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4F8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.infinite,
            painter: _StylizedMapPainter(),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            width: normalizedRadius * 2.2,
            height: normalizedRadius * 2.2,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.45),
                width: 1.4,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: AppColors.primary,
                size: 36,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  label.trim().isNotEmpty ? label.trim() : 'Selected Locality',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 8,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Within $radiusKm km',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 10.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StylizedMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final roadWhite = Paint()
      ..color = Colors.white
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final highway = Paint()
      ..color = const Color(0xFFFDE68A)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final park = Paint()..color = const Color(0xFFD9F3E4);
    final water = Paint()
      ..color = const Color(0xFFBFDBFE)
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke;

    // Subtle green zones.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.04, h * 0.14, w * 0.22, h * 0.34),
          const Radius.circular(14),
        ),
        park,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.72, h * 0.56, w * 0.24, h * 0.32),
          const Radius.circular(14),
        ),
        park,
      );

    // Subtle stream.
    final stream = Path()
      ..moveTo(w * 0.18, 0)
      ..quadraticBezierTo(w * 0.36, h * 0.52, w * 0.28, h);
    canvas.drawPath(stream, water);

    // Grid roads.
    canvas
      ..drawLine(Offset(0, h * 0.30), Offset(w, h * 0.24), roadWhite)
      ..drawLine(Offset(0, h * 0.72), Offset(w, h * 0.66), roadWhite)
      ..drawLine(Offset(w * 0.42, 0), Offset(w * 0.48, h), roadWhite)
      ..drawLine(Offset(w * 0.72, 0), Offset(w * 0.68, h), roadWhite);

    // Highlighted main road.
    final mainRoad = Path()
      ..moveTo(0, h * 0.84)
      ..quadraticBezierTo(w * 0.50, h * 0.55, w, h * 0.20);
    canvas.drawPath(mainRoad, highway);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
