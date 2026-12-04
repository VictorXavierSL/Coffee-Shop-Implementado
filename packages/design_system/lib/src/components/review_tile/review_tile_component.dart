import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../rating_summary/star_row.dart';
import 'review_tile_view_model.dart';

class ReviewTileComponent extends StatelessWidget {
  const ReviewTileComponent({super.key, required this.viewModel});

  final ReviewTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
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
            children: [
              Expanded(
                child: Text(viewModel.authorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
              ),
              Text(viewModel.dateLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
            ],
          ),
          const SizedBox(height: 2),
          StarRow(value: viewModel.rating.toDouble(), size: 14),
          if (viewModel.featured) ...[
            const SizedBox(height: 2),
            Text('Em destaque', style: AppTypography.captionStrong.copyWith(color: c.primary)),
          ],
          if (viewModel.verifiedPurchase || viewModel.hidden) ...[
            const SizedBox(height: 2),
            Text(
              viewModel.hidden ? 'Oculta pela moderação' : 'Comprou este café',
              style: AppTypography.caption.copyWith(color: viewModel.hidden ? c.danger : c.success),
            ),
          ],
          if (viewModel.comment != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(viewModel.comment!, style: AppTypography.bodyLight.copyWith(color: c.textBody)),
          ],
        ],
      ),
    );
  }
}
