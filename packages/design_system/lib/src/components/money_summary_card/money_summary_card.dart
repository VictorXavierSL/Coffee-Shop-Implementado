import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Uma linha do resumo: rótulo e valor já formatado ("R\$ 52,60").
@immutable
class MoneySummaryRow {
  const MoneySummaryRow({required this.label, required this.value, this.strong = false, this.negative = false});
  final String label;
  final String value;

  /// Linha de destaque (lucro).
  final bool strong;

  /// Valor abaixo de zero: cor de atenção (além do sinal no texto).
  final bool negative;
}

/// Resumo em R\$ do dashboard (027 US1): faturamento, descontos, reembolsos, taxas retidas,
/// custo e lucro, com um aviso opcional (ex.: produtos sem custo).
@immutable
class MoneySummaryCardViewModel {
  const MoneySummaryCardViewModel({required this.title, required this.rows, this.warning});
  final String title;
  final List<MoneySummaryRow> rows;
  final String? warning;
}

abstract final class MoneySummaryCardFactory {
  static MoneySummaryCardViewModel make({required String title, required List<MoneySummaryRow> rows, String? warning}) =>
      MoneySummaryCardViewModel(title: title, rows: rows, warning: warning);
}

class MoneySummaryCardComponent extends StatelessWidget {
  const MoneySummaryCardComponent({super.key, required this.viewModel});
  final MoneySummaryCardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(vm.title, style: AppTypography.title.copyWith(color: c.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          for (final r in vm.rows) ...[
            if (r.strong) Divider(height: AppSpacing.md, color: c.border),
            Semantics(
              label: '${r.label}: ${r.value}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(r.label,
                          style: (r.strong ? AppTypography.titleSmall : AppTypography.body)
                              .copyWith(color: r.strong ? c.textPrimary : c.textBody)),
                    ),
                    Text(
                      r.value,
                      style: (r.strong ? AppTypography.price : AppTypography.titleSmall)
                          .copyWith(color: r.negative ? c.danger : (r.strong ? c.primary : c.textPrimary)),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (vm.warning != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: c.star.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 18, color: c.textPrimary),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: Text(vm.warning!, style: AppTypography.caption.copyWith(color: c.textPrimary))),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
