import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'stat_tile_view_model.dart';

class StatTileComponent extends StatelessWidget {
  const StatTileComponent({super.key, required this.viewModel});

  final StatTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final accent = vm.highlight ? c.danger : c.primary;
    return Semantics(
      button: vm.onTap != null,
      label: '${vm.label}: ${vm.value}',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: vm.onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: vm.highlight ? accent : c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(vm.icon, size: 18, color: accent),
                    const Spacer(),
                    if (vm.onTap != null) Icon(Icons.chevron_right_rounded, size: 18, color: c.textSecondary),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(vm.value, style: AppTypography.headline.copyWith(color: c.textPrimary)),
                ),
                Text(vm.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
