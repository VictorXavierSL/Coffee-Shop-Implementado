import '../../app/admin_scene.dart';

abstract interface class AdminReviewDetailCoordinator implements AdminSceneCoordinator {}

class DefaultAdminReviewDetailCoordinator with DefaultAdminSceneCoordinator implements AdminReviewDetailCoordinator {}
