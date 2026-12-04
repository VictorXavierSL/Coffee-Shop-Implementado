import 'package:flutter/widgets.dart';

/// Formulário de avaliação (019): estrelas de entrada, comentário com contador "N/250", erro e
/// botão com loading. O texto digitado volta à cena por [onCommentChanged]; a contagem
/// ([commentCount]) vem pronta da cena, em caracteres como o cliente vê.
@immutable
class RatingFormViewModel {
  const RatingFormViewModel({
    required this.title,
    required this.rating,
    required this.comment,
    required this.commentCount,
    required this.maxLength,
    required this.submitLabel,
    this.subtitle,
    this.errorText,
    this.isSaving = false,
    this.onRatingChanged,
    this.onCommentChanged,
    this.onSubmit,
  });

  /// "Como foi o pedido?" ou o nome do café.
  final String title;
  final String? subtitle;

  /// 0 = ainda sem nota; 1–5.
  final int rating;
  final String comment;
  final int commentCount;
  final int maxLength;
  final String submitLabel;

  /// Erro curto (ex.: "Escolha de 1 a 5 estrelas.").
  final String? errorText;
  final bool isSaving;
  final ValueChanged<int>? onRatingChanged;
  final ValueChanged<String>? onCommentChanged;
  final VoidCallback? onSubmit;

  String get counterLabel => '$commentCount/$maxLength';
  bool get overLimit => commentCount > maxLength;
  bool get canSubmit => rating >= 1 && !overLimit && !isSaving && onSubmit != null;
}
