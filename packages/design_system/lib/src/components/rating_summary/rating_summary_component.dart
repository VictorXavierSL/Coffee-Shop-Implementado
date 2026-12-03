import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'rating_summary_view_model.dart';
import 'star_row.dart';

class RatingSummaryComponent extends StatelessWidget {
  const RatingSummaryComponent({super.key, required this.viewModel});

  final RatingSummaryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (viewModel.isEmpty) {
      return Text(viewModel.countLabel, style: AppTypography.body.copyWith(color: c.textSecondary));
    }
    return Semantics(
      label: 'Nota ${viewModel.averageLabel} de 5, ${viewModel.countLabel}',
      excludeSemantics: true,
      child: Row(
        children: [
          Text(viewModel.averageLabel,
              style: AppTypography.display.copyWith(fontSize: 30, height: 1.1, color: c.textPrimary)),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StarRow(value: viewModel.average, size: 16),
              const SizedBox(height: 2),
              Text(viewModel.countLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
