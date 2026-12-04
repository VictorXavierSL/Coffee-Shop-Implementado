import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../admin_review_detail/admin_review_detail_factory.dart';

abstract interface class AdminReviewsCoordinator implements AdminSceneCoordinator {
  /// Abre o detalhe; termina quando a pessoa volta.
  Future<void> openReview(String orderId);
}

class DefaultAdminReviewsCoordinator with DefaultAdminSceneCoordinator implements AdminReviewsCoordinator {
  @override
  Future<void> openReview(String orderId) => AppNavigator.push<void>(AdminReviewDetailFactory.make(orderId: orderId));
}
