import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'order_rating_view_model.dart';

class OrderRatingView extends StatefulWidget {
  const OrderRatingView({super.key, required this.viewModel});

  final OrderRatingViewModel viewModel;

  @override
  State<OrderRatingView> createState() => _OrderRatingViewState();
}

class _OrderRatingViewState extends State<OrderRatingView> {
  OrderRatingViewModel get vm => widget.viewModel;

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
          final c = context.colors;
          final state = vm.contentState;
          final form = vm.form;
          return PopScope(
            // Com o formulário aberto, "voltar" volta à lista (o rascunho é descartado).
            canPop: form == null,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) vm.closeForm();
            },
            child: Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: state != null
                  ? StateViewComponent(viewModel: state)
                  : form != null
                      ? ListView(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          children: [RatingFormComponent(key: ValueKey(vm.editing!.key), viewModel: form)],
                        )
                      : ListView(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          children: [
                            if (vm.allDone)
                              Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                                child: Text(OrderRatingViewModel.thanks,
                                    style: AppTypography.title.copyWith(color: c.textPrimary)),
                              ),
                            for (final e in vm.entries) ...[
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: c.surface,
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                  border: Border.all(color: c.border),
                                ),
                                child: Row(
                                  children: [
                                    if (!e.isOrder) ...[
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(AppRadius.sm),
                                        child: SizedBox.square(dimension: 48, child: CoffeeArt.forKey(e.productId)),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                    ],
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(e.name, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                                          Text(e.detail, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                                          if (vm.statusLabel(e) != null)
                                            Text(vm.statusLabel(e)!,
                                                style: AppTypography.caption.copyWith(
                                                    color: e.review!.hidden ? c.danger : c.success)),
                                        ],
                                      ),
                                    ),
                                    TextButton(onPressed: () => vm.open(e), child: Text(vm.actionLabel(e))),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                          ],
                        ),
            ),
          );
        },
      ),
    );
  }
}
