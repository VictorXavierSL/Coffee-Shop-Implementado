import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../../primitives/product_image.dart';
import '../action_button/action_button_component.dart';
import '../action_button/action_button_factory.dart';
import 'product_list_tile_view_model.dart';

class ProductListTileComponent extends StatelessWidget {
  const ProductListTileComponent({super.key, required this.viewModel});

  final ProductListTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final rating = vm.rating;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: context.withTapSound(TapKind.secundario, vm.onTap),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Row(
            children: [
              Opacity(
                opacity: vm.isAvailable ? 1 : .5,
                child: ProductImage(heroTag: viewModel.heroTag, 
                  source: vm.imageSource,
                  width: 64,
                  height: 64,
                  radius: AppRadius.md,
                  semanticLabel: vm.title,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vm.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          color: vm.isAvailable ? c.textPrimary : c.textSecondary,
                        )),
                    Text(vm.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (rating != null && rating > 0) ...[
                          Icon(Icons.star_rounded, size: 14, color: c.star),
                          const SizedBox(width: 2),
                          Text(rating.toStringAsFixed(1).replaceAll('.', ','),
                              style: AppTypography.captionStrong.copyWith(color: c.textPrimary)),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Flexible(
                          child: Text(vm.priceLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.captionStrong.copyWith(
                                color: vm.isAvailable ? c.primary : c.textSecondary,
                              )),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (vm.showsFavorite)
                ActionButtonComponent(
                  viewModel: ActionButtonFactory.favorite(isFavorite: vm.isFavorite!, onPressed: vm.onFavorite),
                ),
              if (vm.showsAdd) ...[
                const SizedBox(width: AppSpacing.xxs),
                ActionButtonComponent(viewModel: ActionButtonFactory.addItem(onPressed: vm.onAdd)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
