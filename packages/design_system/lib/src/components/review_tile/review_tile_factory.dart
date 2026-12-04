import 'review_tile_view_model.dart';

abstract final class ReviewTileFactory {
  static ReviewTileViewModel make({
    required String authorName,
    required int rating,
    required String dateLabel,
    String? comment,
    bool verifiedPurchase = false,
    bool hidden = false,
    bool featured = false,
  }) =>
      ReviewTileViewModel(
        authorName: authorName,
        rating: rating.clamp(1, 5),
        dateLabel: dateLabel,
        comment: (comment == null || comment.trim().isEmpty) ? null : comment,
        verifiedPurchase: verifiedPurchase,
        hidden: hidden,
        featured: featured,
      );
}
