import '../../app/admin_scene.dart';

abstract interface class AdminExtrasCoordinator implements AdminSceneCoordinator {}

class DefaultAdminExtrasCoordinator with DefaultAdminSceneCoordinator implements AdminExtrasCoordinator {}
