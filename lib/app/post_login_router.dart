import 'package:core/core.dart';

import '../scenes/address_form/address_form_factory.dart';
import '../scenes/admin_home/admin_home_factory.dart';
import '../scenes/courier_home/courier_home_factory.dart';
import '../scenes/home/home_factory.dart';
import '../scenes/terms_acceptance/terms_acceptance_factory.dart';
import 'app_navigator.dart';

/// Etapas depois de entrar (005 research R8), em ordem.
enum LoginStep {
  /// Aceite dos Termos e da Política (021-A): primeiro acesso por Google/Apple ou versão nova.
  terms,

  /// Endereço obrigatório (014-A): conta sem endereço não chega à Home.
  address,

  home,

  /// Painel de ADM (024 FR-002): sem endereço e sem as funções de cliente.
  adminHome,

  /// Painel do entregador (028): sem endereço e sem as funções de cliente.
  courierHome,
}

/// Fila de etapas pós-login: cada cena que entra (login, cadastro, boas-vindas, Google/Apple)
/// chama [continueWith]; cada etapa, ao terminar, chama de novo com o usuário atualizado.
abstract final class PostLoginRouter {
  static List<LoginStep> stepsFor(User user) => [
        if (!user.termsAccepted) LoginStep.terms,
        if (user.role == UserRole.adm)
          LoginStep.adminHome
        else if (user.role == UserRole.entregador)
          LoginStep.courierHome
        else ...[
          if (!user.hasAddress) LoginStep.address,
          LoginStep.home,
        ],
      ];

  static LoginStep nextFor(User user) => stepsFor(user).first;

  /// Vai para a próxima etapa que falta (limpa a pilha: não se volta ao login).
  static void continueWith(User user) {
    switch (nextFor(user)) {
      case LoginStep.terms:
        AppNavigator.resetTo(TermsAcceptanceFactory.make(onAccepted: continueWith));
      case LoginStep.address:
        AppNavigator.resetTo(AddressFormFactory.make(firstAccess: true, onSaved: continueWith));
      case LoginStep.home:
        AppNavigator.resetTo(HomeFactory.make());
      case LoginStep.adminHome:
        AppNavigator.resetTo(AdminHomeFactory.make());
      case LoginStep.courierHome:
        AppNavigator.resetTo(CourierHomeFactory.make());
    }
  }
}
