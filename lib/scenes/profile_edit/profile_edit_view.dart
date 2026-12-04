import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'profile_edit_view_model.dart';

class ProfileEditView extends StatefulWidget {
  const ProfileEditView({super.key, required this.viewModel, this.imageFor});

  final ProfileEditViewModel viewModel;
  final ImageProvider? Function(String? url)? imageFor;

  @override
  State<ProfileEditView> createState() => _ProfileEditViewState();
}

class _ProfileEditViewState extends State<ProfileEditView> {
  ProfileEditViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final c = context.colors;
          final user = vm.user;
          Widget title(String text) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
                child: Text(text, style: AppTypography.title.copyWith(color: c.textPrimary)),
              );
          return PopScope(
            canPop: !vm.hasChanges,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) vm.back();
            },
            child: Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Center(
                    child: ProfileMugComponent(
                      viewModel: ProfileMugFactory.make(
                        name: user.name,
                        image: widget.imageFor?.call(user.avatarUrl),
                        size: 140,
                        onTap: vm.changePhoto,
                      ),
                    ),
                  ),
                  Center(child: TextButton(onPressed: vm.changePhoto, child: const Text('Trocar foto'))),
                  AppTextFieldComponent(viewModel: vm.nameField),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextFieldComponent(viewModel: vm.usernameField),
                  const SizedBox(height: AppSpacing.md),
                  ActionButtonComponent(viewModel: vm.saveButton),
                  title('Endereço'),
                  ShortcutRowComponent(
                    viewModel: ShortcutRowFactory.make(
                      icon: Icons.place_outlined,
                      label: user.deliveryAddress?.formatted ?? 'Cadastrar endereço',
                      onTap: vm.editAddress,
                    ),
                  ),
                  title('E-mail'),
                  Text(user.email, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.xs),
                  AppTextFieldComponent(viewModel: vm.emailField),
                  if (user.hasPassword) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppTextFieldComponent(viewModel: vm.emailPasswordField),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  ActionButtonComponent(viewModel: vm.emailButton),
                  title(vm.passwordTitle),
                  if (user.hasPassword) ...[
                    AppTextFieldComponent(viewModel: vm.currentPasswordField),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AppTextFieldComponent(viewModel: vm.newPasswordField),
                  const SizedBox(height: AppSpacing.xs),
                  PasswordRulesComponent(viewModel: vm.passwordRules),
                  const SizedBox(height: AppSpacing.sm),
                  ActionButtonComponent(viewModel: vm.passwordButton),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
