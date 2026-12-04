import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../../primitives/product_image.dart';
import 'order_item_tile_view_model.dart';

class OrderItemTileComponent extends StatelessWidget {
  const OrderItemTileComponent({super.key, required this.viewModel});

  final OrderItemTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductImage(source: vm.imageUrl, width: 56, height: 56, semanticLabel: vm.name),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(vm.name, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
              Text('${vm.sizeLabel} · ${vm.quantityLabel}', style: AppTypography.caption.copyWith(color: c.textSecondary)),
              if (vm.customization != null)
                Text(vm.customization!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
            ],
          ),
        ),
        Text(vm.priceLabel, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
      ],
    );
  }
}
