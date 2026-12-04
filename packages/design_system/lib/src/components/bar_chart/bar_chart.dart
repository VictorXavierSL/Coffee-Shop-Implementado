import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Um ponto do gráfico: rótulo curto do eixo ("14h", "03/12"), os dois valores e os mesmos
/// valores já formatados em texto (FR-007: os números não dependem da cor).
@immutable
class BarChartPoint {
  const BarChartPoint({
    required this.label,
    required this.primary,
    required this.secondary,
    required this.primaryText,
    required this.secondaryText,
  });
  final String label;
  final double primary;
  final double secondary;
  final String primaryText;
  final String secondaryText;

  bool get isEmpty => primary == 0 && secondary == 0;
}

/// Gráfico de barras do dashboard (027 US1): faturamento e lucro por hora ou por dia, sem pacote
/// (CustomPainter, R7). Cada barra tem a semântica com os valores, e a tabela embaixo repete os
/// números dos pontos que têm movimento.
@immutable
class BarChartViewModel {
  const BarChartViewModel({
    required this.points,
    required this.primaryLabel,
    required this.secondaryLabel,
    this.emptyText = 'Nenhum pedido neste período.',
    this.showTable = true,
  });
  final List<BarChartPoint> points;
  final String primaryLabel;
  final String secondaryLabel;
  final String emptyText;
  final bool showTable;

  bool get isEmpty => points.every((p) => p.isEmpty);
}

abstract final class BarChartFactory {
  static BarChartViewModel make({
    required List<BarChartPoint> points,
    String primaryLabel = 'Faturamento',
    String secondaryLabel = 'Lucro',
    String emptyText = 'Nenhum pedido neste período.',
    bool showTable = true,
  }) =>
      BarChartViewModel(
        points: points,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        emptyText: emptyText,
        showTable: showTable,
      );
}

class BarChartComponent extends StatelessWidget {
  const BarChartComponent({super.key, required this.viewModel, this.height = 160});
  final BarChartViewModel viewModel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final max = vm.points.fold<double>(0, (m, p) => math.max(m, math.max(p.primary, p.secondary)));
    final min = vm.points.fold<double>(0, (m, p) => math.min(m, math.min(p.primary, p.secondary)));
    final span = (max - min) == 0 ? 1.0 : max - min;
    final labelEvery = math.max(1, (vm.points.length / 6).ceil());

    Widget legend(Color color, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: AppSpacing.xxs),
            Text(text, style: AppTypography.caption.copyWith(color: c.textSecondary)),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(spacing: AppSpacing.md, children: [legend(c.primary, vm.primaryLabel), legend(c.success, vm.secondaryLabel)]),
        const SizedBox(height: AppSpacing.xs),
        if (vm.isEmpty)
          SizedBox(
            height: height,
            child: Center(child: Text(vm.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary))),
          )
        else ...[
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in vm.points)
                  Expanded(
                    child: Semantics(
                      label: '${p.label}: ${vm.primaryLabel} ${p.primaryText}, ${vm.secondaryLabel} ${p.secondaryText}',
                      excludeSemantics: true,
                      child: CustomPaint(
                        painter: _BarPainter(
                          primary: p.primary,
                          secondary: p.secondary,
                          min: min,
                          span: span,
                          primaryColor: c.primary,
                          secondaryColor: c.success,
                          negativeColor: c.danger,
                          baseline: c.border,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < vm.points.length; i++)
                  Expanded(
                    child: i % labelEvery == 0
                        ? Text(vm.points[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.visible,
                            softWrap: false,
                            style: AppTypography.caption.copyWith(color: c.textSecondary, fontSize: 10))
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
          if (vm.showTable) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final p in vm.points.where((p) => !p.isEmpty))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(width: 56, child: Text(p.label, style: AppTypography.caption.copyWith(color: c.textSecondary))),
                    Expanded(
                      child: Text('${vm.primaryLabel} ${p.primaryText}',
                          style: AppTypography.caption.copyWith(color: c.textPrimary)),
                    ),
                    Text('${vm.secondaryLabel} ${p.secondaryText}',
                        style: AppTypography.caption.copyWith(color: p.secondary < 0 ? c.danger : c.textPrimary)),
                  ],
                ),
              ),
          ],
        ],
      ],
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.primary,
    required this.secondary,
    required this.min,
    required this.span,
    required this.primaryColor,
    required this.secondaryColor,
    required this.negativeColor,
    required this.baseline,
  });

  final double primary;
  final double secondary;
  final double min;
  final double span;
  final Color primaryColor;
  final Color secondaryColor;
  final Color negativeColor;
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    double y(double v) => size.height - (v - min) / span * size.height;
    final zero = y(0);
    canvas.drawLine(Offset(0, zero), Offset(size.width, zero), Paint()..color = baseline);
    final gap = math.max(1.0, size.width * 0.12);
    final barWidth = math.max(1.0, (size.width - gap * 3) / 2);
    void bar(double x, double v, Color color) {
      if (v == 0) return;
      final top = math.min(y(v), zero);
      final bottom = math.max(y(v), zero);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x, top, x + barWidth, math.max(bottom, top + 1)), const Radius.circular(2)),
        Paint()..color = v < 0 ? negativeColor : color,
      );
    }

    bar(gap, primary, primaryColor);
    bar(gap * 2 + barWidth, secondary, secondaryColor);
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.primary != primary ||
      old.secondary != secondary ||
      old.min != min ||
      old.span != span ||
      old.primaryColor != primaryColor ||
      old.secondaryColor != secondaryColor;
}
