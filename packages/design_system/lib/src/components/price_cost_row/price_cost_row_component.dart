import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../text_field/app_text_field_component.dart';
import 'price_cost_row_view_model.dart';

class PriceCostRowComponent extends StatelessWidget {
  const PriceCostRowComponent({super.key, required this.viewModel});

  final PriceCostRowViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: vm.lossWarning != null ? c.danger : c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(vm.title, style: AppTypography.titleSmall.copyWith(color: c.textPrimary))),
              if (vm.onIncludedChanged != null)
                Switch.adaptive(value: vm.included, onChanged: vm.onIncludedChanged, activeTrackColor: c.primary),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: AppTextFieldComponent(viewModel: vm.price)),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: AppTextFieldComponent(viewModel: vm.cost)),
              if (vm.extraField != null) ...[
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: AppTextFieldComponent(viewModel: vm.extraField!)),
              ],
            ],
          ),
          if (vm.marginLabel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(vm.marginLabel!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
          ],
          if (vm.lossWarning != null) ...[
            const SizedBox(height: 2),
            Row(children: [
              Icon(Icons.warning_amber_rounded, size: 16, color: c.danger),
              const SizedBox(width: 4),
              Flexible(child: Text(vm.lossWarning!, style: AppTypography.captionStrong.copyWith(color: c.danger))),
            ]),
          ],
        ],
      ),
    );
  }
}
