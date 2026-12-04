import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'terms_acceptance_view_model.dart';

class TermsAcceptanceView extends StatefulWidget {
  const TermsAcceptanceView({super.key, required this.viewModel});
  final TermsAcceptanceViewModel viewModel;

  @override
  State<TermsAcceptanceView> createState() => _TermsAcceptanceViewState();
}

class _TermsAcceptanceViewState extends State<TermsAcceptanceView> {
  TermsAcceptanceViewModel get vm => widget.viewModel;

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
  Widget build(BuildContext context) {
    final c = context.colors;
    return InterScreenHost(
      controller: vm,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: vm,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xxl, AppSpacing.lg, AppSpacing.lg),
                children: [
                  Icon(Icons.gavel_rounded, size: 40, color: c.primary),
                  const SizedBox(height: AppSpacing.md),
                  Text(vm.title, style: AppTypography.display.copyWith(color: c.textPrimary, height: 1.2)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(vm.subtitle, style: AppTypography.body.copyWith(color: c.textSecondary)),
                  if (vm.changesSummary != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: c.primaryContainer,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: Text('O que mudou: ${vm.changesSummary}',
                          style: AppTypography.body.copyWith(color: c.onPrimaryContainer)),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  ActionTileLink(label: 'Termos de Uso', version: vm.versions?.terms, onTap: vm.openTerms),
                  const SizedBox(height: AppSpacing.xs),
                  ActionTileLink(label: 'Política de Privacidade', version: vm.versions?.privacy, onTap: vm.openPrivacy),
                  const SizedBox(height: AppSpacing.md),
                  CheckboxListTile(
                    value: vm.checked,
                    onChanged: vm.toggle,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: c.primary,
                    title: Text('Li e aceito os Termos de Uso e a Política de Privacidade.',
                        style: AppTypography.body.copyWith(color: c.textBody)),
                  ),
                  if (vm.message != null)
                    Text(vm.message!, style: AppTypography.caption.copyWith(color: c.danger)),
                  const SizedBox(height: AppSpacing.md),
                  ActionButtonComponent(viewModel: vm.acceptButton),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(onPressed: vm.logout, child: Text(vm.logoutLabel, style: AppTypography.titleSmall.copyWith(color: c.textSecondary))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Linha "abrir documento" (link com a versão vigente).
class ActionTileLink extends StatelessWidget {
  const ActionTileLink({super.key, required this.label, required this.onTap, this.version});
  final String label;
  final String? version;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Icon(Icons.description_outlined, color: c.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(label, style: AppTypography.titleSmall.copyWith(color: c.textPrimary))),
              if (version != null) Text('v$version', style: AppTypography.caption.copyWith(color: c.textSecondary)),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
