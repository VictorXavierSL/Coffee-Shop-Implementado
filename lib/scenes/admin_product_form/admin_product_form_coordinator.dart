import '../../app/admin_scene.dart';

abstract interface class AdminProductFormCoordinator implements AdminSceneCoordinator {}

class DefaultAdminProductFormCoordinator with DefaultAdminSceneCoordinator implements AdminProductFormCoordinator {}
