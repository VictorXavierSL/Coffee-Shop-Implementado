import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'admin_product_tile_view_model.dart';

class AdminProductTileComponent extends StatelessWidget {
  const AdminProductTileComponent({super.key, required this.viewModel});

  final AdminProductTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final (badgeBg, badgeFg) = switch (vm.status) {
      AdminProductTileStatus.active => (c.success.withValues(alpha: 0.14), c.success),
      AdminProductTileStatus.unavailable => (c.danger.withValues(alpha: 0.12), c.danger),
      AdminProductTileStatus.archived => (c.surfaceVariant, c.textSecondary),
    };
    final muted = vm.status == AdminProductTileStatus.archived;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: vm.onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.primaryContainer, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(Icons.local_cafe_outlined, color: muted ? c.textSecondary : c.primary, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(vm.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleSmall.copyWith(color: muted ? c.textSecondary : c.textPrimary)),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
                          decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(AppRadius.pill)),
                          child: Text(vm.statusLabel, style: AppTypography.captionStrong.copyWith(color: badgeFg)),
                        ),
                      ],
                    ),
                    Text(vm.categoryLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 2),
                    Text(vm.pricesLabel, style: AppTypography.caption.copyWith(color: c.textPrimary)),
                    if (vm.lossWarning != null) ...[
                      const SizedBox(height: 2),
                      Row(children: [
                        Icon(Icons.warning_amber_rounded, size: 14, color: c.danger),
                        const SizedBox(width: 4),
                        Flexible(child: Text(vm.lossWarning!, style: AppTypography.captionStrong.copyWith(color: c.danger))),
                      ]),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
