import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../admin_user_detail/admin_user_detail_factory.dart';

abstract interface class AdminUsersCoordinator implements AdminSceneCoordinator {
  /// Abre a ficha; termina quando a pessoa volta.
  Future<void> openUser(String id, {required bool courier});
}

class DefaultAdminUsersCoordinator with DefaultAdminSceneCoordinator implements AdminUsersCoordinator {
  @override
  Future<void> openUser(String id, {required bool courier}) =>
      AppNavigator.push<void>(AdminUserDetailFactory.make(userId: id, courier: courier));
}
