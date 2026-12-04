import '../../app/admin_scene.dart';

abstract interface class AdminRegionsCoordinator implements AdminSceneCoordinator {}

class DefaultAdminRegionsCoordinator with DefaultAdminSceneCoordinator implements AdminRegionsCoordinator {}
