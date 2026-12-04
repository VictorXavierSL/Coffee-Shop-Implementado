import '../../app/admin_scene.dart';

abstract interface class AdminCategoriesCoordinator implements AdminSceneCoordinator {}

class DefaultAdminCategoriesCoordinator with DefaultAdminSceneCoordinator implements AdminCategoriesCoordinator {}
