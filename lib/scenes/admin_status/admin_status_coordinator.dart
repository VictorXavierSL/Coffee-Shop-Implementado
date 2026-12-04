import '../../app/admin_scene.dart';

abstract interface class AdminStatusCoordinator implements AdminSceneCoordinator {}

class DefaultAdminStatusCoordinator with DefaultAdminSceneCoordinator implements AdminStatusCoordinator {}
