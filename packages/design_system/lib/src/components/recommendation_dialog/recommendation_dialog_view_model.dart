import 'package:flutter/widgets.dart';

/// Popup "INDICAÇÃO DO DIA" da Home (006 US4).
@immutable
class RecommendationDialogViewModel {
  const RecommendationDialogViewModel({
    required this.productName,
    required this.reason,
    this.imageSource,
    this.onView,
    this.onDismiss,
  });

  final String productName;

  /// Já formatado pela cena ("Porque você pediu Americano").
  final String reason;
  final String? imageSource;

  /// "Ver café": abre o detalhe.
  final VoidCallback? onView;

  /// "Agora não": fecha.
  final VoidCallback? onDismiss;
}
