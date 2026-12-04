import '../../app/admin_scene.dart';

abstract interface class AdminFeesCoordinator implements AdminSceneCoordinator {}

class DefaultAdminFeesCoordinator with DefaultAdminSceneCoordinator implements AdminFeesCoordinator {}
