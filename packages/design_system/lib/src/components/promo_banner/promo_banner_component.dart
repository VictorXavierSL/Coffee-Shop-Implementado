import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../../primitives/coffee_art.dart';
import '../../primitives/product_image.dart';
import 'promo_banner_view_model.dart';

/// 327×140, raio 16. Visual da prévia 04: gradiente marrom, xícara no canto e título branco com
/// sombra (sem as faixas escuras do Figma).
class PromoBannerComponent extends StatelessWidget {
  const PromoBannerComponent({super.key, required this.viewModel});

  final PromoBannerViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.sceneColors;
    return AspectRatio(
      aspectRatio: 327 / 140,
      child: Material(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: viewModel.onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Prévia 04: gradiente marrom a 120° e a xícara vista de cima no canto.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: const Alignment(-0.87, -0.5),
                    end: const Alignment(0.87, 0.5),
                    colors: [s.bannerStart, c.primary, s.bannerEnd],
                    stops: const [0, 0.7, 1],
                  ),
                ),
              ),
              if (viewModel.imageSource != null) ProductImage(source: viewModel.imageSource, radius: 0, showFallback: false),
              Positioned(
                right: -8,
                bottom: -18,
                width: 140,
                height: 140,
                child: CoffeeArt(rings: s.bannerCup),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 13, AppSpacing.lg, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: s.promoTag,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(viewModel.tag, style: AppTypography.titleSmall.copyWith(color: Colors.white, height: 1.2)),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Expanded(
                      child: FractionallySizedBox(
                        widthFactor: 0.65,
                        alignment: Alignment.topLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: 204,
                            child: Text(
                              viewModel.title,
                              style: AppTypography.bannerTitle.copyWith(
                                color: Colors.white,
                                height: 1.2,
                                shadows: [Shadow(color: c.scrim, blurRadius: 6, offset: const Offset(0, 2))],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
