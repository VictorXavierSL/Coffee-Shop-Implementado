import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../order_detail/order_detail_factory.dart';
import '../profile_edit/profile_edit_factory.dart';

/// Como o perfil devolve a Home (R1): sair da conta, abrir a aba Favoritos ou o cardápio.
enum ProfileExit { logout, favorites, catalog }

abstract interface class ProfileCoordinator {
  /// Edição (010 US2). Devolve o usuário atualizado, se algo mudou.
  Future<User?> editProfile(User user);

  /// Detalhamento do pedido (016), em andamento ou encerrado (FR-009).
  Future<void> openOrder(String orderId);

  /// Volta à Home pedindo uma ação (sair, Favoritos, cardápio).
  void exit(ProfileExit exit);

  Future<bool> confirmLogout();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultProfileCoordinator implements ProfileCoordinator {
  @override
  Future<User?> editProfile(User user) => AppNavigator.push<User>(ProfileEditFactory.make(user));

  @override
  Future<void> openOrder(String orderId) => AppNavigator.push<void>(OrderDetailFactory.make(orderId));

  @override
  void exit(ProfileExit exit) => AppNavigator.pop<ProfileExit>(exit);

  @override
  Future<bool> confirmLogout() => AppNavigator.confirm(
        title: 'Sair da conta?',
        message: 'Você vai voltar para a tela de login.',
        confirmLabel: 'Sair',
      );

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
