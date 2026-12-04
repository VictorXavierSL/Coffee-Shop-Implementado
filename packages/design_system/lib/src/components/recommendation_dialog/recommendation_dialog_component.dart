import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../../primitives/product_image.dart';
import '../action_button/action_button_component.dart';
import '../action_button/action_button_factory.dart';
import '../action_button/action_button_view_model.dart';
import 'recommendation_dialog_view_model.dart';

/// Conteúdo do popup; a cena o abre com `showDialog`.
class RecommendationDialogComponent extends StatelessWidget {
  const RecommendationDialogComponent({super.key, required this.viewModel});

  final RecommendationDialogViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Dialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('INDICAÇÃO DO DIA',
                style: AppTypography.captionStrong.copyWith(color: c.primary, letterSpacing: 1.4)),
            const SizedBox(height: AppSpacing.md),
            ClipOval(
              child: ProductImage(
                source: viewModel.imageSource,
                width: 112,
                height: 112,
                radius: 56,
                semanticLabel: viewModel.productName,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(viewModel.productName,
                textAlign: TextAlign.center, style: AppTypography.headline.copyWith(color: c.textPrimary)),
            const SizedBox(height: AppSpacing.xxs),
            Text(viewModel.reason,
                textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: c.textSecondary)),
            const SizedBox(height: AppSpacing.lg),
            ActionButtonComponent(
              viewModel: ActionButtonFactory.primary(label: 'Ver café', onPressed: viewModel.onView),
            ),
            const SizedBox(height: AppSpacing.xs),
            ActionButtonComponent(
              viewModel: ActionButtonViewModel(
                label: 'Agora não',
                style: ActionButtonStyle.ghost,
                expand: true,
                onPressed: viewModel.onDismiss,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
