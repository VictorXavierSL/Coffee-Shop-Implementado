import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'register_view_model.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key, required this.viewModel});
  final RegisterViewModel viewModel;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  RegisterViewModel get vm => widget.viewModel;

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget gap() => const SizedBox(height: AppSpacing.md);
    return InterScreenHost(
      controller: vm,
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: vm,
            builder: (context, _) {
              if (vm.stageLabel != null) return _Stage(label: vm.stageLabel!, done: vm.stage == RegisterStage.confirmed);
              final bytes = vm.photoBytes;
              return Column(
                children: [
                  TopBarComponent(viewModel: TopBarFactory.back(title: 'Criar conta', onBack: vm.back)),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        Center(
                          child: Column(children: [
                            AvatarComponent(
                              viewModel: AvatarViewModel(
                                initials: vm.initials,
                                image: bytes == null ? null : MemoryImage(bytes),
                                size: AvatarSize.large,
                                semanticLabel: 'Foto de perfil',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(spacing: AppSpacing.xs, children: [
                              TextButton.icon(
                                onPressed: () => vm.pickPhoto(),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: Text(bytes == null ? 'Escolher foto' : 'Trocar foto'),
                              ),
                              TextButton.icon(
                                onPressed: () => vm.pickPhoto(camera: true),
                                icon: const Icon(Icons.photo_camera_outlined),
                                label: const Text('Câmera'),
                              ),
                              if (bytes != null) TextButton(onPressed: vm.removePhoto, child: const Text('Remover')),
                            ]),
                            if (vm.photoError != null)
                              Text(vm.photoError!, style: AppTypography.caption.copyWith(color: c.danger)),
                            Text('Opcional: sem foto, mostramos suas iniciais.',
                                style: AppTypography.caption.copyWith(color: c.textSecondary)),
                          ]),
                        ),
                        gap(),
                        AppTextFieldComponent(viewModel: vm.nameField),
                        gap(),
                        AppTextFieldComponent(viewModel: vm.usernameField),
                        gap(),
                        AppTextFieldComponent(viewModel: vm.emailField),
                        gap(),
                        AppTextFieldComponent(viewModel: vm.passwordField),
                        const SizedBox(height: AppSpacing.xs),
                        PasswordRulesComponent(viewModel: vm.passwordRules),
                        gap(),
                        CheckboxListTile(
                          value: vm.accepted,
                          onChanged: vm.onAccepted,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: c.primary,
                          title: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text('Li e aceito os ', style: AppTypography.body.copyWith(color: c.textBody)),
                              InkWell(
                                onTap: vm.openTerms,
                                child: Text('Termos de Uso',
                                    style: AppTypography.body.copyWith(color: c.primary, decoration: TextDecoration.underline)),
                              ),
                              Text(' e a ', style: AppTypography.body.copyWith(color: c.textBody)),
                              InkWell(
                                onTap: vm.openPrivacy,
                                child: Text('Política de Privacidade',
                                    style: AppTypography.body.copyWith(color: c.primary, decoration: TextDecoration.underline)),
                              ),
                              Text('.', style: AppTypography.body.copyWith(color: c.textBody)),
                            ],
                          ),
                        ),
                        if (vm.formError != null)
                          Text(vm.formError!, style: AppTypography.caption.copyWith(color: c.danger)),
                        gap(),
                        ActionButtonComponent(viewModel: vm.submitButton),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// "Confirmando e-mail…" → "E-mail confirmado" (simulado, 005 R4).
class _Stage extends StatelessWidget {
  const _Stage({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: AppDurations.normal,
            child: done
                ? Icon(Icons.mark_email_read_rounded, key: const ValueKey('ok'), size: 64, color: c.success)
                : SizedBox(key: const ValueKey('wait'), width: 48, height: 48, child: CircularProgressIndicator(color: c.primary)),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(label, style: AppTypography.headline.copyWith(color: c.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text('Simulado: na demonstração o e-mail é confirmado na hora.',
              style: AppTypography.caption.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}
