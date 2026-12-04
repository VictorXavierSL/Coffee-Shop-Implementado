import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'coupon_tile_view_model.dart';

/// Prévia 04 (grupo 6): bilhete com borda tracejada à esquerda (o código) e a regra à direita.
class CouponTileComponent extends StatelessWidget {
  const CouponTileComponent({super.key, required this.viewModel});

  final CouponTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Opacity(
      opacity: vm.dimmed ? 0.55 : 1,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: c.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(vm.code, style: AppTypography.titleSmall.copyWith(color: c.primary)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vm.rule, style: AppTypography.body.copyWith(color: c.textPrimary)),
                  Row(
                    children: [
                      Flexible(
                        child: Text(vm.dateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(color: c.textSecondary)),
                      ),
                      if (vm.badge != null) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(color: c.danger, borderRadius: BorderRadius.circular(AppRadius.lg)),
                          child: Text(vm.badge!, style: AppTypography.tiny.copyWith(color: c.onPrimary)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (!vm.dimmed && vm.onUse != null)
              vm.isLoading
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : TextButton(
                      key: ValueKey('coupon_use_${vm.code}'),
                      onPressed: context.withTapSound(TapKind.primario, vm.onUse),
                      child: const Text('Usar'),
                    ),
          ],
        ),
      ),
    );
  }
}
