import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'card_preview_view_model.dart';

class CardPreviewComponent extends StatelessWidget {
  const CardPreviewComponent({super.key, required this.viewModel});

  final CardPreviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final s = context.sceneColors;
    final (start, end) = s.cardGradient(viewModel.brand);
    return Semantics(
      label: viewModel.semanticLabel,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1.586,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [start, end]),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Text(viewModel.brandLabel, style: AppTypography.title.copyWith(color: s.onCard)),
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  viewModel.numberLabel,
                  style: AppTypography.headline.copyWith(color: s.onCard, letterSpacing: 2),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      viewModel.holderLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.captionStrong.copyWith(color: s.onCardMuted),
                    ),
                  ),
                  Text(viewModel.expiryLabel, style: AppTypography.captionStrong.copyWith(color: s.onCardMuted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
