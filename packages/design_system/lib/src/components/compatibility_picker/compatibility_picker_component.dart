import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../selectable_chip/selectable_chip_component.dart';
import '../selectable_chip/selectable_chip_factory.dart';
import 'compatibility_picker_view_model.dart';

class CompatibilityPickerComponent extends StatelessWidget {
  const CompatibilityPickerComponent({super.key, required this.viewModel});

  final CompatibilityPickerViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (vm.lockedText != null) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline_rounded, size: 16, color: c.textSecondary),
            const SizedBox(width: 4),
            Expanded(child: Text(vm.lockedText!, style: AppTypography.caption.copyWith(color: c.textSecondary))),
          ]),
          const SizedBox(height: AppSpacing.sm),
        ],
        for (final g in vm.groups) ...[
          Text(g.title, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final o in g.options)
                SelectableChipComponent(
                  viewModel: SelectableChipFactory.category(
                    label: o.label,
                    isSelected: o.isSelected,
                    isEnabled: !vm.locked,
                    onSelected: vm.locked ? null : () => g.onToggle(o.id),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(vm.summary, style: AppTypography.caption.copyWith(color: c.textSecondary)),
        if (vm.warning != null) ...[
          const SizedBox(height: 2),
          Text(vm.warning!, style: AppTypography.captionStrong.copyWith(color: c.danger)),
        ],
      ],
    );
  }
}
