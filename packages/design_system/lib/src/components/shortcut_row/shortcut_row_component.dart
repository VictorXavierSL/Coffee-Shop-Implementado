import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'shortcut_row_view_model.dart';

class ShortcutRowComponent extends StatelessWidget {
  const ShortcutRowComponent({super.key, required this.viewModel});

  final ShortcutRowViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final color = vm.destructive ? c.danger : c.textPrimary;
    return InkWell(
      onTap: context.withTapSound(vm.destructive ? TapKind.destrutivo : TapKind.secundario, vm.onTap),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xxs),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
        child: Row(
          children: [
            Icon(vm.icon, size: 20, color: vm.destructive ? c.danger : c.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(vm.label, style: AppTypography.body.copyWith(color: color))),
            if (vm.trailing != null)
              Text(vm.trailing!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
            if (vm.showChevron) Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}
