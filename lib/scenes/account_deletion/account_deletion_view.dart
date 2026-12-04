import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'account_deletion_view_model.dart';

class AccountDeletionView extends StatefulWidget {
  const AccountDeletionView({super.key, required this.viewModel});
  final AccountDeletionViewModel viewModel;

  @override
  State<AccountDeletionView> createState() => _AccountDeletionViewState();
}

class _AccountDeletionViewState extends State<AccountDeletionView> {
  AccountDeletionViewModel get vm => widget.viewModel;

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
            final p = vm.preview;
            final body = AppTypography.body.copyWith(color: c.textPrimary);
            final title = AppTypography.titleSmall.copyWith(color: c.textPrimary);
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: p == null
                  ? const SizedBox.shrink()
                  : ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        Text('O que é apagado', style: title),
                        for (final d in p.deletes) Text('• $d', style: body),
                        const SizedBox(height: AppSpacing.md),
                        Text('O que fica guardado', style: title),
                        for (final k in p.keeps) Text('• $k', style: body),
                        const SizedBox(height: AppSpacing.lg),
                        if (p.orderInProgress)
                          Text(AccountDeletionViewModel.inProgress, style: body.copyWith(color: c.danger))
                        else ...[
                          AppTextFieldComponent(viewModel: vm.secretField),
                          if (vm.refundLabel != null)
                            CheckboxListTile(
                              key: const ValueKey('accept_refund_loss'),
                              contentPadding: EdgeInsets.zero,
                              value: vm.acceptRefundLoss,
                              onChanged: (v) => vm.onAcceptRefundLoss(v ?? false),
                              title: Text(vm.refundLabel!, style: body),
                            ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        ActionButtonComponent(viewModel: vm.button),
                      ],
                    ),
            );
          },
        ),
      );
}
