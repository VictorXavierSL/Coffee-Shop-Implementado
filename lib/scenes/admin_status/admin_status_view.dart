import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_status_view_model.dart';

class AdminStatusView extends StatefulWidget {
  const AdminStatusView({super.key, required this.viewModel});
  final AdminStatusViewModel viewModel;

  @override
  State<AdminStatusView> createState() => _AdminStatusViewState();
}

class _AdminStatusViewState extends State<AdminStatusView> {
  AdminStatusViewModel get vm => widget.viewModel;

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

  Widget _pair(BuildContext context, (String, String) p) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(children: [
        Expanded(child: Text(p.$1, style: AppTypography.body.copyWith(color: c.textBody))),
        Text(p.$2, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final c = context.colors;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  if (vm.updatedLabel.isNotEmpty)
                    Text(vm.updatedLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  const AdminSectionTitle('Serviços'),
                  for (final s in vm.services) HealthRowComponent(viewModel: s),
                  const AdminSectionTitle('Números'),
                  for (final p in vm.numbers) _pair(context, p),
                  const AdminSectionTitle('Erros nas últimas 24 horas'),
                  if (vm.status != null && vm.errors.isEmpty)
                    Text(AdminStatusViewModel.noErrors, style: AppTypography.body.copyWith(color: c.textSecondary)),
                  for (final e in vm.errors) _pair(context, e),
                ],
              ),
            );
          },
        ),
      );
}
