import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'review_queue_tile_view_model.dart';

class ReviewQueueTileComponent extends StatelessWidget {
  const ReviewQueueTileComponent({super.key, required this.viewModel});

  final ReviewQueueTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final stripe = switch (vm.priority) {
      ReviewQueuePriority.divergence => c.danger,
      ReviewQueuePriority.notReceived => c.star,
      ReviewQueuePriority.awaiting => c.textSecondary,
    };
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: context.withTapSound(TapKind.secundario, vm.onTap),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: stripe),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(vm.reasonLabel, style: AppTypography.titleSmall.copyWith(color: stripe == c.textSecondary ? c.textPrimary : stripe)),
                          ),
                          Text(vm.totalLabel, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('${vm.orderLabel} · ${vm.customerLabel}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.caption.copyWith(color: c.textPrimary)),
                      Text(vm.waitingLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                    ],
                  ),
                ),
              ),
              Center(child: Icon(Icons.chevron_right_rounded, color: c.textSecondary)),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
        ),
      ),
    );
  }
}
