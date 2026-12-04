import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import 'product_detail_view_model.dart';

/// Figma: "High-Fidelity (Detail Item)".
class ProductDetailView extends StatefulWidget {
  const ProductDetailView({super.key, required this.viewModel});

  final ProductDetailViewModel viewModel;

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  ProductDetailViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final state = vm.contentState;
          final ready = state == null && vm.product != null;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            bottomNavigationBar: ready ? _BuyBar(viewModel: vm) : null,
            body: state != null
                ? StateViewComponent(viewModel: state)
                : ready
                    ? _DetailBody(viewModel: vm)
                    : const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.viewModel});

  final ProductDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final product = viewModel.product!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
      children: [
        AspectRatio(
          aspectRatio: 327 / 202,
          child: ProductImage(
            source: product.imageUrl,
            heroTag: 'product-${product.id}', // 013 US2
            radius: AppRadius.lg,
            semanticLabel: product.name,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      style: AppTypography.headline
                          .copyWith(color: c.textPrimary)),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(product.subtitle,
                      style: AppTypography.caption
                          .copyWith(color: c.textSecondary)),
                  if (product.reviewCount > 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    RatingLabel.inline(
                        rating: product.rating, reviewCount: product.reviewCount),
                  ],
                ],
              ),
            ),
            for (final badge in viewModel.features) ...[
              const SizedBox(width: AppSpacing.sm),
              FeatureBadgeComponent(viewModel: badge),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const InsetDivider(),
        const SizedBox(height: AppSpacing.md),
        const SectionTitle('Descrição'),
        const SizedBox(height: AppSpacing.xs),
        _Description(viewModel: viewModel),
        if (viewModel.beanCard case final bean?) ...[
          const SizedBox(height: AppSpacing.lg),
          BeanCardComponent(viewModel: bean),
        ],
        if (viewModel.sensoryScales.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          for (final scale in viewModel.sensoryScales)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: BeanScaleComponent(viewModel: scale),
            ),
        ],
        const SizedBox(height: AppSpacing.lg),
        const SectionTitle('Tamanho'),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (final (i, chip) in viewModel.sizeOptions.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              Expanded(child: SelectableChipComponent(viewModel: chip)),
            ],
          ],
        ),
        if (viewModel.options != null) _Customization(viewModel: viewModel),
        const SizedBox(height: AppSpacing.lg),
        const SectionTitle('Avaliações'),
        const SizedBox(height: AppSpacing.md),
        _Reviews(viewModel: viewModel),
      ],
    );
  }
}

/// Açúcar, Leite (só nos cafés com leite), Adicionais e Observação (023).
class _Customization extends StatelessWidget {
  const _Customization({required this.viewModel});

  final ProductDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    Widget chips(List<SelectableChipViewModel> list) => Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [for (final chip in list) SelectableChipComponent(viewModel: chip)],
        );
    final milk = viewModel.milkOptions;
    final extras = viewModel.extraRows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.lg),
        const SectionTitle('Açúcar'),
        const SizedBox(height: AppSpacing.md),
        chips(viewModel.sugarOptions),
        if (milk.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionTitle('Leite'),
          const SizedBox(height: AppSpacing.md),
          chips(milk),
        ],
        if (extras.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionTitle('Adicionais'),
          const SizedBox(height: AppSpacing.xs),
          for (final row in extras) ExtraStepperRowComponent(viewModel: row),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppTextFieldComponent(viewModel: viewModel.noteField),
      ],
    );
  }
}

class _Reviews extends StatelessWidget {
  const _Reviews({required this.viewModel});

  final ProductDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final summary = viewModel.ratingSummary;
    final loading = viewModel.isReviewsLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary != null) RatingSummaryComponent(viewModel: summary),
        // 019: avaliar este café (quem recebeu e ainda não avaliou) ou o aviso.
        if (viewModel.isRatingOpen) ...[
          const SizedBox(height: AppSpacing.sm),
          RatingFormComponent(viewModel: viewModel.ratingForm),
          TextButton(onPressed: viewModel.closeRating, child: const Text('Cancelar')),
        ] else if (viewModel.canRateHere)
          TextButton(onPressed: viewModel.openRating, child: const Text('Avaliar este café'))
        else if (viewModel.showOnlyBuyers) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(ProductDetailViewModel.onlyBuyers, style: AppTypography.caption.copyWith(color: c.textSecondary)),
        ],
        if (viewModel.myHiddenReview != null) ...[
          const SizedBox(height: AppSpacing.sm),
          ReviewTileComponent(viewModel: viewModel.myHiddenReview!),
        ],
        for (final tile in viewModel.reviewTiles) ...[
          const SizedBox(height: AppSpacing.sm),
          ReviewTileComponent(viewModel: tile),
        ],
        // Loading compacto da 004 só na seção.
        if (loading)
          const SizedBox(
            height: StateViewComponent.compactSize + AppSpacing.md,
            child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
          ),
        if (viewModel.reviewsFailed) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(InterScreenTexts.reviewsFailed, style: AppTypography.body.copyWith(color: c.textSecondary)),
          const SizedBox(height: AppSpacing.xs),
          ActionButtonComponent(viewModel: viewModel.retryReviewsButton),
        ] else if (viewModel.canLoadMoreReviews) ...[
          const SizedBox(height: AppSpacing.sm),
          ActionButtonComponent(viewModel: viewModel.moreReviewsButton),
        ],
      ],
    );
  }
}

class _Description extends StatelessWidget {
  const _Description({required this.viewModel});

  final ProductDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = viewModel.product!.description;
    final expanded = viewModel.isDescriptionExpanded;
    final short = text.length > 110 && !expanded
        ? '${text.substring(0, 110).trimRight()}.. '
        : '$text ';

    return Text.rich(
      TextSpan(
        style: AppTypography.bodyLight.copyWith(color: c.textSecondary),
        children: [
          TextSpan(text: short),
          if (text.length > 110)
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: GestureDetector(
                onTap: viewModel.toggleDescription,
                child: Text(
                  expanded ? 'Ler menos' : 'Ler mais',
                  style: AppTypography.titleSmall.copyWith(color: c.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BuyBar extends StatelessWidget {
  const _BuyBar({required this.viewModel});

  final ProductDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        boxShadow: AppShadows.bottomBar,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Preço',
                      style: AppTypography.body
                          .copyWith(color: c.textMuted, height: 1.2)),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(viewModel.priceLabel,
                      style: AppTypography.price.copyWith(color: c.primary)),
                ],
              ),
              const SizedBox(width: 34),
              Expanded(
                  child: ActionButtonComponent(viewModel: viewModel.buyButton)),
            ],
          ),
        ),
      ),
    );
  }
}
