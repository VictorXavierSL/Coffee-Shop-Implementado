import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Tom do selo: cada situação ou papel tem uma cor do tema.
enum StatusBadgeTone { success, danger, warning, info, neutral }

/// Selo de situação ou papel no Painel de ADM (026): ativa, suspensa, bloqueada por tentativas,
/// em análise, ADM, entregador.
@immutable
class StatusBadgeViewModel {
  const StatusBadgeViewModel({required this.label, required this.tone});
  final String label;
  final StatusBadgeTone tone;
}

abstract final class StatusBadgeFactory {
  static StatusBadgeViewModel make(String label, StatusBadgeTone tone) => StatusBadgeViewModel(label: label, tone: tone);

  /// Situação da conta pelo código da API (`active`, `suspended`, `under_review`) e o bloqueio
  /// por tentativas.
  static List<StatusBadgeViewModel> forAccount({required String status, required String role, bool locked = false}) => [
        switch (status) {
          'suspended' => make('Suspensa', StatusBadgeTone.danger),
          'under_review' => make('Em análise', StatusBadgeTone.warning),
          _ => make('Ativa', StatusBadgeTone.success),
        },
        if (locked) make('Bloqueada por tentativas', StatusBadgeTone.warning),
        if (role == 'adm') make('ADM', StatusBadgeTone.info),
        if (role == 'entregador') make('Entregador', StatusBadgeTone.info),
      ];
}

class StatusBadgeComponent extends StatelessWidget {
  const StatusBadgeComponent({super.key, required this.viewModel});
  final StatusBadgeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (viewModel.tone) {
      StatusBadgeTone.success => c.success,
      StatusBadgeTone.danger => c.danger,
      StatusBadgeTone.warning => c.star,
      StatusBadgeTone.info => c.primary,
      StatusBadgeTone.neutral => c.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(viewModel.label, style: AppTypography.captionStrong.copyWith(color: color)),
    );
  }
}
