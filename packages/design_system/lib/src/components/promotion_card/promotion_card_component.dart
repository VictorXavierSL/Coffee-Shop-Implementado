import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../action_button/action_button_component.dart';
import 'promotion_card_view_model.dart';

class PromotionCardComponent extends StatelessWidget {
  const PromotionCardComponent({super.key, required this.viewModel});

  final PromotionCardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.sceneColors;
    final vm = viewModel;
    final onBanner = vm.isHighlighted;
    final text = onBanner ? s.onStage : c.textBody;
    final muted = onBanner ? s.onStageMuted : c.textSecondary;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        color: onBanner ? null : c.surface,
        gradient: onBanner
            ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [s.bannerStart, s.bannerEnd])
            : null,
        border: onBanner ? null : Border.all(color: c.surfaceVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: vm.semanticLabel,
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(color: s.promoTag, borderRadius: BorderRadius.circular(AppRadius.sm)),
                  child: Text(vm.tag, style: AppTypography.captionStrong.copyWith(color: c.onPrimary)),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(vm.title, style: AppTypography.headline.copyWith(color: text)),
                const SizedBox(height: AppSpacing.xs),
                Text(vm.rule, style: AppTypography.body.copyWith(color: muted)),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: onBanner ? s.onStageMuted : c.primary),
                      ),
                      child: Text(vm.couponCode,
                          style: AppTypography.titleSmall.copyWith(color: onBanner ? s.onStage : c.primary, letterSpacing: 1)),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(vm.validityLabel, style: AppTypography.caption.copyWith(color: muted))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ActionButtonComponent(viewModel: vm.saveButton),
              if (vm.productsButton != null) ActionButtonComponent(viewModel: vm.productsButton!),
            ],
          ),
        ],
      ),
    );
  }
}
