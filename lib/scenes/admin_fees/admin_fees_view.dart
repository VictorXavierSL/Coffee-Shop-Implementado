import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_fees_view_model.dart';

class AdminFeesView extends StatefulWidget {
  const AdminFeesView({super.key, required this.viewModel});
  final AdminFeesViewModel viewModel;

  @override
  State<AdminFeesView> createState() => _AdminFeesViewState();
}

class _AdminFeesViewState extends State<AdminFeesView> {
  AdminFeesViewModel get vm => widget.viewModel;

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
            final muted = AppTypography.caption.copyWith(color: context.colors.textSecondary);
            const gap = SizedBox(height: AppSpacing.sm);
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: !vm.isReady
                  ? const SizedBox.shrink()
                  : AdminPage(
                      children: [
                        Text(vm.lastChangeLabel, style: muted),
                        const AdminSectionTitle('Entrega pela distância'),
                        AppTextFieldComponent(viewModel: vm.baseField),
                        gap,
                        AppTextFieldComponent(viewModel: vm.baseKmField),
                        gap,
                        AppTextFieldComponent(viewModel: vm.perKmField),
                        gap,
                        AppTextFieldComponent(viewModel: vm.maxField),
                        const SizedBox(height: AppSpacing.xs),
                        Text(vm.example, style: muted),
                        const AdminSectionTitle('Cancelamento'),
                        AppTextFieldComponent(viewModel: vm.cancellationField),
                        const SizedBox(height: AppSpacing.xs),
                        Text('Vale também para pedido recusado e cliente ausente.', style: muted),
                        const SizedBox(height: AppSpacing.lg),
                        Text('Os pedidos já feitos mantêm as taxas da compra. A senha é pedida a cada salvamento.', style: muted),
                        gap,
                        ActionButtonComponent(viewModel: vm.saveButton),
                      ],
                    ),
            );
          },
        ),
      );
}
