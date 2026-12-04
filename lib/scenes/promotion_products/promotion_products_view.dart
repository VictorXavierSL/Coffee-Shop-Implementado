import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'promotion_products_view_model.dart';

/// Cafés da promoção (022-A): a dica do cupom e as linhas com "+".
class PromotionProductsView extends StatefulWidget {
  const PromotionProductsView({super.key, required this.viewModel});

  final PromotionProductsViewModel viewModel;

  @override
  State<PromotionProductsView> createState() => _PromotionProductsViewState();
}

class _PromotionProductsViewState extends State<PromotionProductsView> {
  PromotionProductsViewModel get vm => widget.viewModel;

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
    final c = context.colors;
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final state = vm.contentState;
          final tiles = vm.tiles;
          final hint = vm.hint;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: state != null
                ? StateViewComponent(viewModel: state)
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: tiles.length + (hint == null ? 0 : 1),
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, i) {
                      if (hint != null && i == 0) {
                        return Text(hint, style: AppTypography.body.copyWith(color: c.textSecondary));
                      }
                      return ProductListTileComponent(viewModel: tiles[i - (hint == null ? 0 : 1)]);
                    },
                  ),
          );
        },
      ),
    );
  }
}
