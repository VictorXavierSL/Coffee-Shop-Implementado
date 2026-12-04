import '../../app/admin_scene.dart';

abstract interface class AdminRatingsCoordinator implements AdminSceneCoordinator {}

class DefaultAdminRatingsCoordinator with DefaultAdminSceneCoordinator implements AdminRatingsCoordinator {}
