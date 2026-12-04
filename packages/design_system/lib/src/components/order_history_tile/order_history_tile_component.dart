import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'order_history_tile_view_model.dart';

class OrderHistoryTileComponent extends StatelessWidget {
  const OrderHistoryTileComponent({super.key, required this.viewModel});

  final OrderHistoryTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final (bg, fg) = switch (vm.tone) {
      OrderStatusTone.ok => (c.success.withValues(alpha: 0.15), c.success),
      OrderStatusTone.bad => (c.danger.withValues(alpha: 0.15), c.danger),
      OrderStatusTone.neutral => (c.primaryContainer, c.primary),
    };
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: context.withTapSound(TapKind.secundario, vm.onTap),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Icon(Icons.local_cafe_outlined, color: c.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${vm.title} · ${vm.dateLabel}',
                        style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                    const SizedBox(height: 2),
                    Text(vm.itemsLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(vm.totalLabel, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
                    child: Text(vm.statusLabel, style: AppTypography.tiny.copyWith(color: fg)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
