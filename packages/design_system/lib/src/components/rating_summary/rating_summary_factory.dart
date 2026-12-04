import 'rating_summary_view_model.dart';

abstract final class RatingSummaryFactory {
  static RatingSummaryViewModel make({required double average, required int count}) =>
      count <= 0 ? empty() : RatingSummaryViewModel(average: average.clamp(0, 5).toDouble(), count: count);

  /// Café sem avaliações: "Ainda sem avaliações".
  static RatingSummaryViewModel empty() => const RatingSummaryViewModel(average: 0, count: 0);
}
