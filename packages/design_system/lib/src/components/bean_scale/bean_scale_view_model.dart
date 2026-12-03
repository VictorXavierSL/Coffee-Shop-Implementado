import 'package:flutter/widgets.dart';

/// Uma linha da escala sensorial do detalhe (006): rótulo, 5 grãos e o valor ("3,5").
@immutable
class BeanScaleViewModel {
  const BeanScaleViewModel({required this.label, required this.value});

  /// "Acidez", "Doçura", "Amargor", "Corpo".
  final String label;

  /// 0–5, passo 0,5. Índice sem valor não vira linha (a cena o esconde).
  final double value;

  String get valueLabel => value.toStringAsFixed(1).replaceAll('.', ',');
}
