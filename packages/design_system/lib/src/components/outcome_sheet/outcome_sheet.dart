import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../big_action_button/big_action_button.dart';

/// Uma opção do resultado na porta ("Cliente recebeu", "Cliente ausente", "Recusado").
@immutable
class OutcomeOption {
  const OutcomeOption({required this.label, required this.icon, required this.tone, required this.onSelected});
  final String label;
  final IconData icon;
  final BigActionTone tone;
  final VoidCallback onSelected;
}

/// Folha do resultado na porta (028 US2): as opções em botões grandes. A confirmação
/// (`Confirmar: <opção>?`) fica com quem abre a folha.
@immutable
class OutcomeSheetViewModel {
  const OutcomeSheetViewModel({required this.title, required this.options, this.hint});
  final String title;
  final String? hint;
  final List<OutcomeOption> options;
}

abstract final class OutcomeSheetFactory {
  static OutcomeSheetViewModel make({required String title, required List<OutcomeOption> options, String? hint}) =>
      OutcomeSheetViewModel(title: title, options: options, hint: hint);

  /// Texto da confirmação de uma opção.
  static String confirmText(String option) => 'Confirmar: $option?';
}

class OutcomeSheetComponent extends StatelessWidget {
  const OutcomeSheetComponent({super.key, required this.viewModel});
  final OutcomeSheetViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(vm.title, style: AppTypography.headline.copyWith(color: c.textPrimary)),
          if (vm.hint != null) Text(vm.hint!, style: AppTypography.body.copyWith(color: c.textSecondary)),
          const SizedBox(height: AppSpacing.md),
          for (final o in vm.options) ...[
            BigActionButtonComponent(
              viewModel: BigActionButtonFactory.make(label: o.label, icon: o.icon, tone: o.tone, onPressed: o.onSelected),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
