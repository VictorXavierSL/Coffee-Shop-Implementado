import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_order_detail_view_model.dart';

class AdminOrderDetailView extends StatefulWidget {
  const AdminOrderDetailView({super.key, required this.viewModel});
  final AdminOrderDetailViewModel viewModel;

  @override
  State<AdminOrderDetailView> createState() => _AdminOrderDetailViewState();
}

class _AdminOrderDetailViewState extends State<AdminOrderDetailView> {
  AdminOrderDetailViewModel get vm => widget.viewModel;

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
  Widget build(BuildContext context) => InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final title = AppTypography.titleSmall.copyWith(color: context.colors.textPrimary);
            List<Widget> section(String label, List<SummaryRowViewModel> rows) => rows.isEmpty
                ? const []
                : [
                    Text(label, style: title),
                    const SizedBox(height: AppSpacing.xs),
                    for (final r in rows) SummaryRowComponent(viewModel: r),
                    const SizedBox(height: AppSpacing.lg),
                  ];
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  ...section('Pedido', vm.headerRows),
                  ...section('Itens', vm.itemRows),
                  ...section('Valores', vm.valueRows),
                  ...section('Pagamento', vm.paymentRows),
                  ...section('Entrega', vm.deliveryRows),
                  if (vm.canAssign) ...[
                    ActionButtonComponent(viewModel: ActionButtonFactory.outline(label: vm.assignLabel, onPressed: vm.assignCourier)),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  ...section('Histórico de etapas', vm.timelineRows),
                ],
              ),
            );
          },
        ),
      );
}
