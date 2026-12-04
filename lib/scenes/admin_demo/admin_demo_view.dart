import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_demo_view_model.dart';

class AdminDemoView extends StatefulWidget {
  const AdminDemoView({super.key, required this.viewModel});
  final AdminDemoViewModel viewModel;

  @override
  State<AdminDemoView> createState() => _AdminDemoViewState();
}

class _AdminDemoViewState extends State<AdminDemoView> {
  AdminDemoViewModel get vm => widget.viewModel;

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
            final c = context.colors;
            final title = AppTypography.titleSmall.copyWith(color: c.textPrimary);
            List<Widget> buttons(Iterable<ActionButtonViewModel> list) => [
                  for (final b in list) ...[
                    ActionButtonComponent(viewModel: b),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ];
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Text('Pedido', style: title),
                  const SizedBox(height: AppSpacing.xs),
                  if (vm.orders.isEmpty)
                    Text('Nenhum pedido ainda.', style: AppTypography.body.copyWith(color: c.textSecondary))
                  else
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [for (final chip in vm.orderChips) SelectableChipComponent(viewModel: chip)],
                    ),
                  const SizedBox(height: AppSpacing.md),
                  ...buttons(vm.orderOperations.map(vm.buttonFor)),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Geral', style: title),
                  const SizedBox(height: AppSpacing.xs),
                  ...buttons(vm.generalOperations.map(vm.buttonFor)),
                  ActionButtonComponent(viewModel: vm.resetButton),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Inter telas', style: title),
                  const SizedBox(height: AppSpacing.xs),
                  ...buttons(vm.forceButtons),
                ],
              ),
            );
          },
        ),
      );
}
