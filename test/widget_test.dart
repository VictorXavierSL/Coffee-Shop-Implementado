import 'package:coffee_shop/scenes/launch/launch_coordinator.dart';
import 'package:coffee_shop/scenes/launch/launch_server.dart';
import 'package:coffee_shop/scenes/launch/launch_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

/// Cena "invisível" (Launch): decide entre fila pós-login, boas-vindas e Onboarding.
class FakeLaunchServer implements LaunchServer {
  FakeLaunchServer({required this.hasSession, this.error, this.account, this.rememberedError});

  @override
  final bool hasSession;
  final ApiException? error;
  final RememberedAccount? account;
  final ApiException? rememberedError;
  bool discarded = false;

  @override
  Future<User> validateSession() async {
    if (error != null) throw error!;
    return testUser;
  }

  @override
  void discardSession() => discarded = true;

  @override
  Future<RememberedAccount?> remembered() async {
    if (rememberedError != null) throw rememberedError!;
    return account;
  }
}

class FakeLaunchCoordinator implements LaunchCoordinator {
  String? destination;

  @override
  void signedIn(User user) => destination = 'home';

  @override
  void goToWelcome(RememberedAccount account) => destination = 'welcome';

  @override
  void goToOnboarding() => destination = 'onboarding';

  @override
  void goToLogin() => destination = 'login';

  @override
  void goToAccountState(ApiException error) => destination = 'account:${error.code}';
}

const rememberedAna = RememberedAccount(
  name: 'Ana Souza',
  initials: 'AS',
  loginHint: 'ana@coffee.dev',
  provider: AuthProvider.password,
  sessionActive: false,
);

void main() {
  LaunchViewModel make(FakeLaunchServer server, FakeLaunchCoordinator coordinator) =>
      LaunchViewModel(server: server, coordinator: coordinator, minimumSplash: Duration.zero);

  test('sem sessão salva e sem conta lembrada → Onboarding', () async {
    final coordinator = FakeLaunchCoordinator();
    await make(FakeLaunchServer(hasSession: false), coordinator).start();
    expect(coordinator.destination, 'onboarding');
  });

  test('sessão válida → fila pós-login', () async {
    final coordinator = FakeLaunchCoordinator();
    await make(FakeLaunchServer(hasSession: true), coordinator).start();
    expect(coordinator.destination, 'home');
  });

  test('token expirado → descarta sessão e vai para Onboarding', () async {
    final server = FakeLaunchServer(hasSession: true, error: unauthorized);
    final coordinator = FakeLaunchCoordinator();
    await make(server, coordinator).start();
    expect(server.discarded, isTrue);
    expect(coordinator.destination, 'onboarding');
  });

  test('conta lembrada neste aparelho → boas-vindas (005 US5)', () async {
    final coordinator = FakeLaunchCoordinator();
    await make(FakeLaunchServer(hasSession: false, account: rememberedAna), coordinator).start();
    expect(coordinator.destination, 'welcome');
  });

  test('token vencido com conta lembrada → boas-vindas', () async {
    final server = FakeLaunchServer(hasSession: true, error: unauthorized, account: rememberedAna);
    final coordinator = FakeLaunchCoordinator();
    await make(server, coordinator).start();
    expect(server.discarded, isTrue);
    expect(coordinator.destination, 'welcome');
  });
}
