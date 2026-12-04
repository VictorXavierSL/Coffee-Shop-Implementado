import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'audit_entry_tile_view_model.dart';

class AuditEntryTileComponent extends StatelessWidget {
  const AuditEntryTileComponent({super.key, required this.viewModel});

  final AuditEntryTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    Widget change(String label, String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xxs),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: '$label: ', style: AppTypography.captionStrong.copyWith(color: c.textSecondary)),
              TextSpan(text: text, style: AppTypography.caption.copyWith(color: c.textPrimary)),
            ]),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.history_rounded, size: 18, color: c.primary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(vm.actionLabel, style: AppTypography.titleSmall.copyWith(color: c.textPrimary))),
              Text(vm.dateLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [vm.adminLabel, if (vm.targetLabel != null) vm.targetLabel!].join(' · '),
            style: AppTypography.caption.copyWith(color: c.textSecondary),
          ),
          if (vm.beforeText != null) change('Antes', vm.beforeText!),
          if (vm.afterText != null) change('Depois', vm.afterText!),
        ],
      ),
    );
  }
}
