import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'progress_steps_view_model.dart';

/// Barras com rótulo da etapa atual. Cada barra enche com uma animação curta; ao pular etapas,
/// enchem em sequência (atraso por índice). "Reduzir movimento" = sem animação.
class ProgressStepsComponent extends StatelessWidget {
  const ProgressStepsComponent({super.key, required this.viewModel});

  final ProgressStepsViewModel viewModel;

  static const fill = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final steps = viewModel.steps;
    return Semantics(
      label: 'Etapa: ${viewModel.currentLabel}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      height: 6,
                      color: c.surfaceVariant,
                      alignment: Alignment.centerLeft,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: switch (steps[i].state) {
                          ProgressStepState.full => 1.0,
                          ProgressStepState.current => 0.5,
                          ProgressStepState.empty => 0.0,
                        }),
                        duration: reduce ? Duration.zero : fill + Duration(milliseconds: 120 * i),
                        curve: Curves.easeOut,
                        builder: (context, v, _) => FractionallySizedBox(
                          widthFactor: v,
                          child: Container(color: c.primary),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(viewModel.currentLabel, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
        ],
      ),
    );
  }
}
