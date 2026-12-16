import 'package:flutter/material.dart';

import '../extensions/app_theme_extension.dart';
import '../radius/app_radius.dart';
import '../typography/app_typography.dart';

/// Responsive horizontally-scrollable data table styled with Home Tutorly tokens.
class AppDataTable extends StatelessWidget {
  /// Creates an [AppDataTable].
  const AppDataTable({
    required this.columns,
    required this.rows,
    super.key,
  });

  /// Column definitions.
  final List<DataColumn> columns;

  /// Row definitions.
  final List<DataRow> rows;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: themeExt.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: themeExt.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStatePropertyAll(themeExt.brandSurface),
            headingTextStyle: AppTypography.labelLarge.copyWith(
              color: themeExt.textPrimary,
            ),
            dataTextStyle: AppTypography.bodyMedium.copyWith(
              color: themeExt.textPrimary,
            ),
            columns: columns,
            rows: rows,
          ),
        ),
      ),
    );
  }
}
