import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../action_button/action_button_component.dart';
import '../cart_item_tile/cart_item_tile_component.dart';
import '../state_view/state_view_component.dart';
import 'cart_panel_view_model.dart';

/// Conteúdo do painel lateral do carrinho. A entrada pela direita e o véu são do navegador do
/// app (`AppNavigator.showCartPanel`); aqui só o desenho.
class CartPanelComponent extends StatelessWidget {
  const CartPanelComponent({super.key, required this.viewModel});

  final CartPanelViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Material(
      color: c.background,
      child: SafeArea(
        left: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(vm.title, style: AppTypography.headline.copyWith(color: c.textPrimary)),
                    ),
                  ),
                  ActionButtonComponent(viewModel: vm.close),
                ],
              ),
            ),
            SizedBox(
              height: 2,
              child: vm.isBusy ? LinearProgressIndicator(color: c.primary, backgroundColor: c.surfaceVariant) : null,
            ),
            if (vm.notice != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vm.notice!, style: AppTypography.body.copyWith(color: c.onPrimaryContainer)),
                      if (vm.noticeAction != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        ActionButtonComponent(viewModel: vm.noticeAction!),
                      ],
                    ],
                  ),
                ),
              ),
            Expanded(
              child: vm.state != null
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: StateViewComponent(viewModel: vm.state!),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: vm.lines.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (_, i) => CartItemTileComponent(viewModel: vm.lines[i]),
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                boxShadow: AppShadows.bottomBar,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Subtotal', style: AppTypography.body.copyWith(color: c.textBody))),
                      Text(vm.subtotalLabel, style: AppTypography.price.copyWith(color: c.textPrimary)),
                    ],
                  ),
                  if (vm.couponLabel != null)
                    Text(vm.couponLabel!, style: AppTypography.captionStrong.copyWith(color: c.success)),
                  const SizedBox(height: AppSpacing.sm),
                  ActionButtonComponent(viewModel: vm.openCart.copyWith(expand: true)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
