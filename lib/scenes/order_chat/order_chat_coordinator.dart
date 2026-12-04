import '../../app/admin_scene.dart';

abstract interface class OrderChatCoordinator implements AdminSceneCoordinator {}

class DefaultOrderChatCoordinator with DefaultAdminSceneCoordinator implements OrderChatCoordinator {}
