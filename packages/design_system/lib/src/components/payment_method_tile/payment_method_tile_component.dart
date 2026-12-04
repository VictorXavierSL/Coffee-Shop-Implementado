import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'payment_method_tile_view_model.dart';

class PaymentMethodTileComponent extends StatelessWidget {
  const PaymentMethodTileComponent({super.key, required this.viewModel});

  final PaymentMethodTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Semantics(
      button: true,
      selected: vm.isSelected,
      label: vm.detail == null ? vm.title : '${vm.title}, ${vm.detail}',
      excludeSemantics: true,
      child: Material(
        color: vm.isSelected ? c.primaryContainer : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: vm.isSelected ? c.primary : c.surfaceVariant, width: vm.isSelected ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: context.withTapSound(TapKind.selecao, vm.onTap),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(vm.icon, size: 22, color: c.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vm.title, style: AppTypography.titleSmall.copyWith(color: c.textBody)),
                      if (vm.detail != null)
                        Text(vm.detail!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                    ],
                  ),
                ),
                Icon(
                  vm.isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  size: 20,
                  color: vm.isSelected ? c.primary : c.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
