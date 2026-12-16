import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_layout_tokens.dart';
import '../tokens/app_typography.dart';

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
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: const WidgetStatePropertyAll(AppColors.surface),
            headingTextStyle: AppTypography.labelLarge,
            dataTextStyle: AppTypography.bodyMedium,
            columns: columns,
            rows: rows,
          ),
        ),
      ),
    );
  }
}
