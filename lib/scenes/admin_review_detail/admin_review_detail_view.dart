import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_review_detail_view_model.dart';

class AdminReviewDetailView extends StatefulWidget {
  const AdminReviewDetailView({super.key, required this.viewModel});
  final AdminReviewDetailViewModel viewModel;

  @override
  State<AdminReviewDetailView> createState() => _AdminReviewDetailViewState();
}

class _AdminReviewDetailViewState extends State<AdminReviewDetailView> {
  AdminReviewDetailViewModel get vm => widget.viewModel;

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
            List<Widget> section(String label, List<SummaryRowViewModel> rows) => rows.isEmpty
                ? const []
                : [AdminSectionTitle(label), for (final r in rows) SummaryRowComponent(viewModel: r)];
            final buttons = vm.decisionButtons;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  ...section('Pedido', vm.headerRows),
                  ...section('Marcações', vm.markRows),
                  ...section('Itens', vm.itemRows),
                  ...section('Valores e entrega', vm.valueRows),
                  ...section('Decisão', vm.decisionRows),
                  ActionButtonComponent(viewModel: vm.chatButton),
                  const SizedBox(height: AppSpacing.xs),
                  if (buttons.isNotEmpty) ...[
                    const AdminSectionTitle('Decidir'),
                    for (final b in buttons) ...[
                      ActionButtonComponent(viewModel: b),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                ],
              ),
            );
          },
        ),
      );
}
