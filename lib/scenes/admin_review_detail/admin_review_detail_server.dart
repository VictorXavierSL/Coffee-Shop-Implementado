import 'package:core/core.dart';

abstract interface class AdminReviewDetailServer {
  Future<ReviewDetail> review(String orderId);

  /// A primeira decisão vale: outra já tomada → `409 review_already_decided` (com quem e quando).
  Future<ReviewDetail> decide(String orderId, String decision, String note);
}

class DefaultAdminReviewDetailServer implements AdminReviewDetailServer {
  DefaultAdminReviewDetailServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<ReviewDetail> review(String orderId) => _operation.review(orderId);

  @override
  Future<ReviewDetail> decide(String orderId, String decision, String note) => _operation.decide(orderId, decision, note);
}
