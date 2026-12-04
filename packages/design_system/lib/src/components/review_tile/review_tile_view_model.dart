import 'package:flutter/widgets.dart';

/// Uma avaliação na lista do detalhe (006 US2). O texto é mostrado literalmente.
@immutable
class ReviewTileViewModel {
  const ReviewTileViewModel({
    required this.authorName,
    required this.rating,
    required this.dateLabel,
    this.comment,
    this.verifiedPurchase = false,
    this.hidden = false,
    this.featured = false,
  });

  /// 026: "Em destaque" (escolhida pela loja, no topo da lista).
  final bool featured;

  /// 019: selo "Comprou este café".
  final bool verifiedPurchase;

  /// 019: a avaliação do próprio cliente, oculta pela moderação (026).
  final bool hidden;

  /// Nome curto ("Carla M.").
  final String authorName;

  /// 1–5.
  final int rating;

  /// Já formatada pela cena ("12/11/2026").
  final String dateLabel;
  final String? comment;
}
