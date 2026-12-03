import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/app_navigator.dart';

/// Folha de autorização **simulada** do Google/Apple (005 US3; `docs/SIMULACOES.md`): na
/// demonstração não abre o provedor de verdade; mostra a conta de demonstração e pede "Continuar".
Future<bool> showProviderSheet(AuthProvider provider) async {
  final context = AppNavigator.navigatorKey.currentContext;
  if (context == null) return false;
  final name = provider == AuthProvider.apple ? 'Apple' : 'Google';
  final account = provider == AuthProvider.apple ? 'Caio Apple · caio.apple@coffee.dev' : 'Bia Google · bia.google@coffee.dev';
  final ok = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final c = context.colors;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Entrar com $name', style: AppTypography.headline.copyWith(color: c.textPrimary)),
              const SizedBox(height: AppSpacing.xs),
              Text('Simulado: na demonstração o login do $name não é aberto de verdade.',
                  style: AppTypography.caption.copyWith(color: c.textSecondary)),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  border: Border.all(color: c.border),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Row(children: [
                  Icon(Icons.account_circle_outlined, color: c.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(account, style: AppTypography.body.copyWith(color: c.textBody))),
                ]),
              ),
              const SizedBox(height: AppSpacing.lg),
              ActionButtonComponent(
                viewModel: ActionButtonFactory.primary(label: 'Continuar', onPressed: () => Navigator.of(context).pop(true)),
              ),
            ],
          ),
        ),
      );
    },
  );
  return ok ?? false;
}
