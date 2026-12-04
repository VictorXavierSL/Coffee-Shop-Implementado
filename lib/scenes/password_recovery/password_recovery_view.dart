import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'password_recovery_view_model.dart';

class PasswordRecoveryView extends StatefulWidget {
  const PasswordRecoveryView({super.key, required this.viewModel});
  final PasswordRecoveryViewModel viewModel;

  @override
  State<PasswordRecoveryView> createState() => _PasswordRecoveryViewState();
}

class _PasswordRecoveryViewState extends State<PasswordRecoveryView> {
  PasswordRecoveryViewModel get vm => widget.viewModel;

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
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: vm,
            builder: (context, _) => Column(
              children: [
                TopBarComponent(viewModel: TopBarFactory.back(title: 'Recuperar senha', onBack: vm.back)),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      if (vm.step == RecoveryStep.identify) ...[
                        Text('Informe o e-mail ou o usuário da conta. Enviamos um código de 6 números.',
                            style: AppTypography.body.copyWith(color: c.textSecondary)),
                        const SizedBox(height: AppSpacing.lg),
                        AppTextFieldComponent(viewModel: vm.identifierField),
                        const SizedBox(height: AppSpacing.lg),
                        ActionButtonComponent(viewModel: vm.requestButton),
                      ] else ...[
                        if (vm.notice != null)
                          Text(vm.notice!, style: AppTypography.body.copyWith(color: c.textSecondary)),
                        if (vm.inboxAvailable) ...[
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: vm.openDemoInbox,
                            icon: const Text('📬'),
                            label: const Text('Caixa de demonstração'),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        CodeInputComponent(viewModel: vm.codeInput),
                        const SizedBox(height: AppSpacing.md),
                        AppTextFieldComponent(viewModel: vm.passwordField),
                        const SizedBox(height: AppSpacing.xs),
                        PasswordRulesComponent(viewModel: vm.passwordRules),
                        const SizedBox(height: AppSpacing.lg),
                        ActionButtonComponent(viewModel: vm.resetButton),
                        TextButton(
                          onPressed: vm.canAskAgain ? vm.askAgain : null,
                          child: Text(vm.askAgainLabel),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
