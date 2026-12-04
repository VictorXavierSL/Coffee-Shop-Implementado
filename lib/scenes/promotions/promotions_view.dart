import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'promotions_view_model.dart';

/// Promoções (022-A US2): cards empilhados, o do banner primeiro.
class PromotionsView extends StatefulWidget {
  const PromotionsView({super.key, required this.viewModel});

  final PromotionsViewModel viewModel;

  @override
  State<PromotionsView> createState() => _PromotionsViewState();
}

class _PromotionsViewState extends State<PromotionsView> {
  PromotionsViewModel get vm => widget.viewModel;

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
          final cards = vm.cards;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: state != null
                ? StateViewComponent(viewModel: state)
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: cards.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (_, i) => PromotionCardComponent(viewModel: cards[i]),
                  ),
          );
        },
      ),
    );
  }
}
