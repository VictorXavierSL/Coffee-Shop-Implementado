import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'notification_tile_view_model.dart';

class NotificationTileComponent extends StatelessWidget {
  const NotificationTileComponent({super.key, required this.viewModel});

  final NotificationTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Semantics(
      button: vm.onTap != null,
      label: vm.unread ? 'Não lida. ${vm.title}' : vm.title,
      excludeSemantics: false,
      child: Material(
        color: vm.unread ? c.primary.withValues(alpha: 0.08) : c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: context.withTapSound(TapKind.secundario, vm.onTap),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.primary.withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: Icon(vm.icon, size: 22, color: c.primary),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vm.title,
                          style: (vm.unread ? AppTypography.titleSmall : AppTypography.body).copyWith(color: c.textPrimary)),
                      const SizedBox(height: 2),
                      Text(vm.body, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                      const SizedBox(height: 2),
                      Text(vm.timeLabel, style: AppTypography.tiny.copyWith(color: c.textMuted)),
                    ],
                  ),
                ),
                if (vm.unread)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.xs, top: 6),
                    child: Container(
                      key: const ValueKey('notification_unread_dot'),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
