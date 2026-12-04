import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'map_summary_view_model.dart';

class MapSummaryComponent extends StatelessWidget {
  const MapSummaryComponent({super.key, required this.viewModel});

  final MapSummaryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Row(
      children: [
        Icon(Icons.route_rounded, color: c.primary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(vm.stage, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
              if (vm.detail != null)
                Text(vm.detail!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
            ],
          ),
        ),
        if (vm.courierName != null)
          Text(vm.courierName!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
      ],
    );
  }
}
