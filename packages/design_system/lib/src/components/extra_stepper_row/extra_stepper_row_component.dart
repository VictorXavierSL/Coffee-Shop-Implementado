import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../quantity_stepper/quantity_stepper_component.dart';
import 'extra_stepper_row_view_model.dart';

class ExtraStepperRowComponent extends StatelessWidget {
  const ExtraStepperRowComponent({super.key, required this.viewModel});

  final ExtraStepperRowViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hint = !viewModel.isAvailable ? 'Esgotado' : (viewModel.atLimit ? viewModel.limitHint : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(viewModel.name, style: AppTypography.body.copyWith(color: c.textPrimary)),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  hint == null ? viewModel.priceLabel : '${viewModel.priceLabel} · $hint',
                  style: AppTypography.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          QuantityStepperComponent(viewModel: viewModel.stepper),
        ],
      ),
    );
  }
}
