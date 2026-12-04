import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_user_detail_view_model.dart';

class AdminUserDetailView extends StatefulWidget {
  const AdminUserDetailView({super.key, required this.viewModel});
  final AdminUserDetailViewModel viewModel;

  @override
  State<AdminUserDetailView> createState() => _AdminUserDetailViewState();
}

class _AdminUserDetailViewState extends State<AdminUserDetailView> {
  AdminUserDetailViewModel get vm => widget.viewModel;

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
            List<Widget> section(String label, List<SummaryRowViewModel> rows) =>
                rows.isEmpty ? const [] : [AdminSectionTitle(label), for (final r in rows) SummaryRowComponent(viewModel: r)];
            final actions = vm.actions;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  Wrap(spacing: 4, runSpacing: 4, children: [for (final b in vm.badges) StatusBadgeComponent(viewModel: b)]),
                  ...section('Dados', vm.dataRows),
                  ...section('Entregas', vm.counterRows),
                  if (actions.isNotEmpty) ...[
                    const AdminSectionTitle('Ações'),
                    for (final a in actions) ...[
                      ActionButtonComponent(viewModel: a),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                  ...section('Histórico de ações de ADM', vm.historyRows),
                ],
              ),
            );
          },
        ),
      );
}
