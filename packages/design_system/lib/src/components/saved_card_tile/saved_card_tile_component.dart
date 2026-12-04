import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'saved_card_tile_view_model.dart';

/// Prévia 04 (grupo 6): mini cartão em gradiente de café, textos e a lixeira à direita.
class SavedCardTileComponent extends StatelessWidget {
  const SavedCardTileComponent({super.key, required this.viewModel});

  final SavedCardTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(colors: [c.primary, c.coffeeDeep]),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(vm.title, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                Text(vm.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          if (vm.isRemoving)
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
          else
            Semantics(
              button: true,
              label: vm.removeLabel,
              excludeSemantics: true,
              child: IconButton(
                key: const ValueKey('saved_card_remove'),
                onPressed: context.withTapSound(TapKind.destrutivo, vm.onRemove),
                icon: Icon(Icons.delete_outline_rounded, color: c.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
