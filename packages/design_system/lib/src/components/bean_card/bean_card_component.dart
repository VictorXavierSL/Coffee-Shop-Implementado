import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../../illustrations/bean_bag_art.dart';
import 'bean_card_view_model.dart';

class BeanCardComponent extends StatelessWidget {
  const BeanCardComponent({super.key, required this.viewModel});

  final BeanCardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          BeanBagArt(artKey: viewModel.artKey, size: 52),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('GRÃO',
                    style: AppTypography.tiny.copyWith(color: c.primary, fontSize: 10, letterSpacing: 1.2)),
                Text(viewModel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                if (viewModel.detail.isNotEmpty)
                  Text(viewModel.detail, style: AppTypography.caption.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
