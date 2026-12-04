import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'login_view_model.dart';

/// A View só desenha o que a ViewModel expõe e repassa os eventos.
class LoginView extends StatefulWidget {
  const LoginView({super.key, required this.viewModel});

  final LoginViewModel viewModel;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  LoginViewModel get vm => widget.viewModel;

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
                Text('Entrar', style: AppTypography.display.copyWith(color: c.textPrimary, height: 1.2)),
                const SizedBox(height: AppSpacing.xs),
                Text('Acesse sua conta para pedir seu café.', style: AppTypography.body.copyWith(color: c.textSecondary)),
                const SizedBox(height: AppSpacing.xl),
                AppTextFieldComponent(viewModel: vm.identifierField),
                const SizedBox(height: AppSpacing.md),
                AppTextFieldComponent(viewModel: vm.passwordField),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: vm.isLoading ? null : vm.forgotPassword,
                    child: Text('Esqueci minha senha', style: AppTypography.captionStrong.copyWith(color: c.primary)),
                  ),
                ),
                if (vm.formError != null) ...[
                  Text(vm.formError!, style: AppTypography.caption.copyWith(color: c.danger)),
                  const SizedBox(height: AppSpacing.sm),
                ],
                ActionButtonComponent(viewModel: vm.submitButton),
                const SizedBox(height: AppSpacing.md),
                Row(children: [
                  Expanded(child: Divider(color: c.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                    child: Text('ou', style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  ),
                  Expanded(child: Divider(color: c.border)),
                ]),
                const SizedBox(height: AppSpacing.md),
                ProviderButtonComponent(viewModel: vm.googleButton),
                const SizedBox(height: AppSpacing.sm),
                ProviderButtonComponent(viewModel: vm.appleButton),
                const SizedBox(height: AppSpacing.xs),
                // 024 FR-002a: Google/Apple não servem para conta ADM.
                Text(LoginViewModel.staffNotice,
                    textAlign: TextAlign.center, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Ainda não tem conta?', style: AppTypography.body.copyWith(color: c.textSecondary)),
                    TextButton(
                      onPressed: vm.isLoading ? null : vm.openRegister,
                      child: Text('Criar conta', style: AppTypography.titleSmall.copyWith(color: c.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                // Prévia 04: a conta de demonstração fica num cartão discreto.
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: c.border),
                  ),
                  child: Text(vm.demoHint, style: AppTypography.caption.copyWith(color: c.textBody, height: 1.6)),
                ),
                const SizedBox(height: AppSpacing.lg),
                StudyFooterComponent(viewModel: vm.footer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
