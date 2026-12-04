import '../../app/admin_scene.dart';

abstract interface class AdminUserDetailCoordinator implements AdminSceneCoordinator {}

class DefaultAdminUserDetailCoordinator with DefaultAdminSceneCoordinator implements AdminUserDetailCoordinator {}
