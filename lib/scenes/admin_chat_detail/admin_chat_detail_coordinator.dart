import '../../app/admin_scene.dart';

abstract interface class AdminChatDetailCoordinator implements AdminSceneCoordinator {}

class DefaultAdminChatDetailCoordinator with DefaultAdminSceneCoordinator implements AdminChatDetailCoordinator {}
