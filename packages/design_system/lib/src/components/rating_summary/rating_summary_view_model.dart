import 'package:flutter/widgets.dart';

/// Resumo das avaliações do detalhe (006 US2): nota média grande, estrelas e o total.
@immutable
class RatingSummaryViewModel {
  const RatingSummaryViewModel({required this.average, required this.count});

  /// 0–5, uma casa (calculada pelo servidor).
  final double average;
  final int count;

  bool get isEmpty => count == 0;

  String get averageLabel => average.toStringAsFixed(1).replaceAll('.', ',');

  String get countLabel => isEmpty
      ? 'Ainda sem avaliações'
      : count == 1
          ? '1 avaliação'
          : '$count avaliações';
}
