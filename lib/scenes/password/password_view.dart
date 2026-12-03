import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'password_view_model.dart';

class PasswordView extends StatefulWidget {
  const PasswordView({super.key, required this.viewModel});
  final PasswordViewModel viewModel;

  @override
  State<PasswordView> createState() => _PasswordViewState();
}

class _PasswordViewState extends State<PasswordView> {
  PasswordViewModel get vm => widget.viewModel;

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
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xxl, AppSpacing.lg, AppSpacing.lg),
              children: [
                Center(child: AvatarComponent(viewModel: vm.avatar)),
                const SizedBox(height: AppSpacing.md),
                Text(vm.greeting, textAlign: TextAlign.center, style: AppTypography.headline.copyWith(color: c.textPrimary)),
                Text(vm.account.loginHint, textAlign: TextAlign.center, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                if (vm.reason != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(vm.reason!, textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: c.textBody)),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (vm.usesProvider) ...[
                  ProviderButtonComponent(viewModel: vm.providerButton),
                  if (vm.error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(vm.error!, style: AppTypography.caption.copyWith(color: c.danger)),
                  ],
                ] else ...[
                  AppTextFieldComponent(viewModel: vm.passwordField),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: vm.forgotPassword,
                      child: Text('Esqueci minha senha', style: AppTypography.captionStrong.copyWith(color: c.primary)),
                    ),
                  ),
                  ActionButtonComponent(viewModel: vm.submitButton),
                ],
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: vm.useAnotherAccount,
                  child: Text('Entrar com outra conta', style: AppTypography.titleSmall.copyWith(color: c.textSecondary)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
