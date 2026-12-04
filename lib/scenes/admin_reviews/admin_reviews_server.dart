import 'package:core/core.dart';

abstract interface class AdminReviewsServer {
  /// `GET /admin/reviews`: divergência → não recebido → aguardando; o mais antigo primeiro.
  Future<List<ReviewQueueItem>> queue();
}

class DefaultAdminReviewsServer implements AdminReviewsServer {
  DefaultAdminReviewsServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<List<ReviewQueueItem>> queue() => _operation.reviews();
}
