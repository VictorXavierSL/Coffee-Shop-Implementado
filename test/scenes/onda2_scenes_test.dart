import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_texts.dart';
import 'package:coffee_shop/app/post_login_router.dart';
import 'package:coffee_shop/scenes/address_form/address_form_coordinator.dart';
import 'package:coffee_shop/scenes/address_form/address_form_server.dart';
import 'package:coffee_shop/scenes/address_form/address_form_view_model.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_coordinator.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_server.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_view_model.dart';
import 'package:coffee_shop/scenes/register/register_coordinator.dart';
import 'package:coffee_shop/scenes/register/register_server.dart';
import 'package:coffee_shop/scenes/register/register_view_model.dart';
import 'package:coffee_shop/scenes/terms_acceptance/terms_acceptance_coordinator.dart';
import 'package:coffee_shop/scenes/terms_acceptance/terms_acceptance_server.dart';
import 'package:coffee_shop/scenes/terms_acceptance/terms_acceptance_view_model.dart';
import 'package:coffee_shop/scenes/welcome/welcome_coordinator.dart';
import 'package:coffee_shop/scenes/welcome/welcome_server.dart';
import 'package:coffee_shop/scenes/welcome/welcome_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../widget_test.dart' show rememberedAna;

const _address = DeliveryAddress(
  cep: '77001002',
  street: 'Quadra 104 Norte',
  district: 'Plano Diretor Norte',
  block: 'Quadra 104 Norte',
  lot: '10',
  formatted: 'Quadra 104 Norte, Lote 10 — Plano Diretor Norte, Palmas - TO',
);

User _user({bool terms = true, bool address = true}) => User(
      id: 'u_x',
      name: 'Joana Prado',
      email: 'joana@coffee.dev',
      memberSince: DateTime(2026, 12, 2),
      termsAccepted: terms,
      deliveryAddress: address ? _address : null,
    );

const _versions = LegalVersions(terms: '1.0.0', privacy: '1.0.0');

// ------------------------------------------------------------------ cadastro

class FakeRegisterServer implements RegisterServer {
  ApiException? error;
  LegalVersions? accepted;
  PickedPhoto? photo;
  int uploads = 0;

  @override
  Future<LegalVersions> currentVersions() async => _versions;

  @override
  Future<AuthResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required LegalVersions acceptedTerms,
  }) async {
    if (error != null) throw error!;
    accepted = acceptedTerms;
    final user = _user(address: false);
    return AuthResult(session: Session(token: 't', user: user));
  }

  @override
  Future<User> uploadAvatar(PickedPhoto photo) async {
    uploads++;
    return _user(address: false);
  }

  @override
  Future<PickedPhoto?> pickPhoto({required bool camera}) async => photo;
}

class FakeRegisterCoordinator implements RegisterCoordinator {
  User? registeredUser;
  final events = <String>[];

  @override
  void registered(User user) => registeredUser = user;

  @override
  void openDocument(LegalType type) => events.add('doc:${type.name}');

  @override
  void back() => events.add('back');

  @override
  void showError(String message) => events.add('error:$message');
}

// ----------------------------------------------------------------- recuperação

class FakeRecoveryServer implements PasswordRecoveryServer {
  ApiException? resetError;
  String? requested;
  String? resetCode;

  @override
  Future<void> requestCode(String identifier) async => requested = identifier;

  @override
  Future<void> reset({required String identifier, required String code, required String newPassword}) async {
    if (resetError != null) throw resetError!;
    resetCode = code;
  }

  @override
  Future<DemoMessage?> latestDemoMessage(String identifier) async =>
      DemoMessage(subject: 'Código', body: 'Seu código: 123456', createdAt: DateTime(2026));

  @override
  Future<bool> demoInboxAvailable(String identifier) async => true;
}

class FakeRecoveryCoordinator implements PasswordRecoveryCoordinator {
  String? doneMessage;
  DemoMessage? shown;

  @override
  void done(String message) => doneMessage = message;

  @override
  void back() {}

  @override
  Future<void> showDemoMessage(DemoMessage? message) async => shown = message;
}

// ------------------------------------------------------------------- endereço

class FakeAddressServer implements AddressFormServer {
  CepResult? result;
  ApiException? lookupError;
  ApiException? saveError;
  DeliveryAddress? saved;

  @override
  DeliveryAddress? current;

  @override
  Future<CepResult> lookup(String cep) async {
    if (lookupError != null) throw lookupError!;
    return result ?? CepResult(cep: cep, street: 'Quadra 104 Norte', district: 'Plano Diretor Norte');
  }

  @override
  Future<User> save(DeliveryAddress address) async {
    if (saveError != null) throw saveError!;
    saved = address;
    return _user();
  }

  /// 014-B: sem ponto configurado, o mapa "está fora" e o endereço é salvo pendente.
  AddressLocation? location;
  ApiException? previewError;

  @override
  Future<AddressLocation> locate(DeliveryAddress address) async =>
      location ?? (throw const ApiException(statusCode: 503, code: 'server_unavailable', message: 'x'));

  @override
  Future<RoutePreview> preview(MapPoint point) async {
    if (previewError != null) throw previewError!;
    return RoutePreview(
      destination: point,
      route: MapRoute(points: [const MapPoint(-10.1845, -48.3336), point], distanceMeters: 1200, durationSeconds: 170),
      distanceMeters: 1200,
      deliveryFee: 5,
      source: MapSource.osm,
    );
  }

  bool loggedOut = false;

  @override
  Future<void> logout() async => loggedOut = true;
}

class FakeAddressCoordinator implements AddressFormCoordinator {
  User? savedUser;
  bool closed = false;
  bool didLogOut = false;

  @override
  void saved(User user) => savedUser = user;

  @override
  void close() => closed = true;

  @override
  void loggedOut() => didLogOut = true;
}

// -------------------------------------------------------------- boas-vindas

class FakeWelcomeServer implements WelcomeServer {
  ApiException? error;
  bool forgot = false;
  AuthProvider? externalWith;

  @override
  Future<User> resume() async {
    if (error != null) throw error!;
    return testUser;
  }

  @override
  Future<void> forget() async => forgot = true;

  @override
  Future<User> external(AuthProvider provider) async {
    externalWith = provider;
    return testUser;
  }
}

class FakeWelcomeCoordinator implements WelcomeCoordinator {
  FakeWelcomeCoordinator({this.authorizes = true});
  final bool authorizes;
  final events = <String>[];

  @override
  void signedIn(User user) => events.add('in');

  @override
  void askPassword(RememberedAccount account, {bool expired = false}) => events.add(expired ? 'password:expired' : 'password');

  @override
  Future<bool> authorize(AuthProvider provider) async {
    events.add('sheet:${provider.apiValue}');
    return authorizes;
  }

  @override
  void goToLogin() => events.add('login');

  @override
  void openDocument(LegalType type) => events.add('doc:${type.apiValue}');
}

// ------------------------------------------------------------------- aceite

class FakeTermsServer implements TermsAcceptanceServer {
  String? summary;
  ApiException? acceptError;
  LegalVersions? accepted;

  @override
  Future<({LegalVersions versions, String? changesSummary})> load() async => (versions: _versions, changesSummary: summary);

  @override
  Future<User> accept(LegalVersions versions) async {
    if (acceptError != null) throw acceptError!;
    accepted = versions;
    return _user();
  }

  bool loggedOut = false;

  @override
  Future<void> logout() async => loggedOut = true;
}

class FakeTermsCoordinator implements TermsAcceptanceCoordinator {
  User? acceptedUser;
  bool didLogOut = false;
  final opened = <LegalType>[];

  @override
  void accepted(User user) => acceptedUser = user;

  @override
  void openDocument(LegalType type) => opened.add(type);

  @override
  void loggedOut() => didLogOut = true;
}

void main() {
  tearDown(InterScreenEnvironment.reset);

  group('PostLoginRouter (005 R8)', () {
    test('termos → endereço → Home, nessa ordem', () {
      expect(PostLoginRouter.stepsFor(_user(terms: false, address: false)),
          [LoginStep.terms, LoginStep.address, LoginStep.home]);
      expect(PostLoginRouter.nextFor(_user(terms: false)), LoginStep.terms);
      expect(PostLoginRouter.nextFor(_user(address: false)), LoginStep.address);
      expect(PostLoginRouter.nextFor(_user()), LoginStep.home);
    });
  });

  group('Cadastro (005 US2)', () {
    late FakeRegisterServer server;
    late FakeRegisterCoordinator coordinator;
    late RegisterViewModel vm;

    setUp(() {
      server = FakeRegisterServer();
      coordinator = FakeRegisterCoordinator();
      vm = RegisterViewModel(server: server, coordinator: coordinator, stageDuration: Duration.zero);
    });

    void fill({String password = 'cafe1234'}) {
      vm.onName('Joana Prado');
      vm.onUsername('joana.prado');
      vm.onEmail('joana@coffee.dev');
      vm.onPassword(password);
    }

    test('sem marcar o aceite o botão fica desabilitado', () {
      fill();
      expect(vm.submitButton.isEnabled, isFalse);
      vm.onAccepted(true);
      expect(vm.submitButton.isEnabled, isTrue);
    });

    test('senha fraca: erro no campo e não chama o servidor', () async {
      fill(password: 'abcdefgh');
      vm.onAccepted(true);
      await vm.submit();
      expect(vm.passwordField.errorText, 'Use ao menos um número.');
      expect(server.accepted, isNull);
    });

    test('cadastro envia as versões aceitas, passa pelas etapas e segue', () async {
      fill();
      vm.onAccepted(true);
      await vm.submit();
      await pumpEventQueue();
      expect(server.accepted?.terms, '1.0.0');
      expect(coordinator.registeredUser, isNotNull);
      expect(vm.stage, RegisterStage.confirmed);
    });

    test('foto escolhida é enviada depois do cadastro', () async {
      server.photo = const PickedPhoto([0x89, 0x50, 0x4E, 0x47], 'image/png');
      await vm.pickPhoto();
      expect(vm.photoBytes, isNotNull);
      fill();
      vm.onAccepted(true);
      await vm.submit();
      expect(server.uploads, 1);
    });

    test('e-mail já usado aparece no campo de e-mail', () async {
      server.error = const ApiException(statusCode: 409, code: 'email_taken', message: 'x');
      fill();
      vm.onAccepted(true);
      await vm.submit();
      expect(vm.emailField.errorText, InterScreenTexts.emailTaken);
      expect(coordinator.registeredUser, isNull);
    });

    test('sniffImage reconhece JPG e PNG pelos bytes', () {
      expect(sniffImage([0xFF, 0xD8, 0xFF, 0x00]), 'image/jpeg');
      expect(sniffImage([0x89, 0x50, 0x4E, 0x47]), 'image/png');
      expect(sniffImage([0x47, 0x49, 0x46]), isNull);
    });
  });

  group('Recuperação de senha (005 US6)', () {
    test('pede o código, troca a senha e volta com o aviso', () async {
      final server = FakeRecoveryServer();
      final coordinator = FakeRecoveryCoordinator();
      final vm = PasswordRecoveryViewModel(server: server, coordinator: coordinator, identifier: 'ana');
      await vm.requestCode();
      expect(server.requested, 'ana');
      expect(vm.step, RecoveryStep.reset);
      expect(vm.notice, InterScreenTexts.codeSent);

      await vm.openDemoInbox();
      expect(coordinator.shown?.body, contains('123456'));

      vm.onCode('123456');
      vm.onNewPassword('nova1234');
      await vm.reset();
      expect(server.resetCode, '123456');
      expect(coordinator.doneMessage, InterScreenTexts.passwordChanged);
    });

    test('código errado fica no campo do código', () async {
      final server = FakeRecoveryServer()
        ..resetError = const ApiException(statusCode: 400, code: 'invalid_code', message: 'x');
      final vm = PasswordRecoveryViewModel(server: server, coordinator: FakeRecoveryCoordinator(), identifier: 'ana');
      await vm.requestCode();
      vm.onCode('000000');
      vm.onNewPassword('nova1234');
      await vm.reset();
      expect(vm.codeError, InterScreenTexts.invalidCode);
    });
  });

  group('Endereço (014-A)', () {
    test('CEP com 8 dígitos preenche rua e setor; salva e segue', () async {
      final server = FakeAddressServer();
      final coordinator = FakeAddressCoordinator();
      final vm = AddressFormViewModel(server: server, coordinator: coordinator, firstAccess: true);
      expect(vm.saveButton.isEnabled, isFalse);
      vm.onCepChanged('77001-002');
      await pumpEventQueue();
      expect(vm.cepOk, isTrue);
      expect(vm.street, 'Quadra 104 Norte');
      expect(vm.district, 'Plano Diretor Norte');
      vm.onBlock('Quadra 104 Norte');
      vm.onLot('10');
      await vm.save();
      expect(server.saved?.cep, '77001002');
      expect(coordinator.savedUser, isNotNull);
    });

    test('plano B do CEP: avisa e deixa digitar rua e setor', () async {
      final server = FakeAddressServer()..result = const CepResult(cep: '77001002', fromFallback: true);
      final vm = AddressFormViewModel(server: server, coordinator: FakeAddressCoordinator(), firstAccess: true);
      vm.onCepChanged('77001002');
      await pumpEventQueue();
      expect(vm.cepOk, isTrue);
      expect(vm.cepNote, InterScreenTexts.cepFallback);
      expect(vm.streetField.isEnabled, isTrue);
    });

    test('fora de Palmas: erro no CEP e não salva', () async {
      final server = FakeAddressServer()
        ..lookupError = const ApiException(statusCode: 422, code: 'outside_service_area', message: 'x');
      final vm = AddressFormViewModel(server: server, coordinator: FakeAddressCoordinator(), firstAccess: true);
      vm.onCepChanged('01001000');
      await pumpEventQueue();
      expect(vm.cepOk, isFalse);
      expect(vm.cepField.errorText, InterScreenTexts.outsideServiceArea);
      expect(vm.saveButton.isEnabled, isFalse);
    });

    test('quadra e lote vazios não chamam o servidor', () async {
      final server = FakeAddressServer();
      final vm = AddressFormViewModel(server: server, coordinator: FakeAddressCoordinator(), firstAccess: true);
      vm.onCepChanged('77001002');
      await pumpEventQueue();
      await vm.save();
      expect(server.saved, isNull);
      expect(vm.blockField.errorText, isNotNull);
      expect(vm.lotField.errorText, isNotNull);
    });
  });

  group('Boas-vindas (005 US5)', () {
    test('sessão ativa: "Entrar" retoma; vencida no servidor: pede a senha', () async {
      final coordinator = FakeWelcomeCoordinator();
      final active = RememberedAccount(
          name: rememberedAna.name,
          initials: 'AS',
          loginHint: rememberedAna.loginHint,
          provider: AuthProvider.password,
          sessionActive: true);
      final server = FakeWelcomeServer();
      await WelcomeViewModel(account: active, server: server, coordinator: coordinator).enter();
      expect(coordinator.events, ['in']);

      server.error = const ApiException(statusCode: 401, code: 'session_expired', message: 'x');
      await WelcomeViewModel(account: active, server: server, coordinator: coordinator).enter();
      expect(coordinator.events.last, 'password:expired');
    });

    test('sessão inativa vai direto à senha; "Trocar de conta" esquece o aparelho', () async {
      final coordinator = FakeWelcomeCoordinator();
      final server = FakeWelcomeServer();
      final vm = WelcomeViewModel(account: rememberedAna, server: server, coordinator: coordinator);
      await vm.enter();
      expect(coordinator.events, ['password']);
      await vm.switchAccount();
      expect(server.forgot, isTrue);
      expect(coordinator.events.last, 'login');
    });
  });

  group('Aceite dos termos (021-A)', () {
    test('primeiro acesso: título "Antes de começar"; aceite envia as versões', () async {
      final server = FakeTermsServer();
      final coordinator = FakeTermsCoordinator();
      final vm = TermsAcceptanceViewModel(server: server, coordinator: coordinator);
      await vm.load();
      expect(vm.title, 'Antes de começar');
      await vm.accept();
      expect(server.accepted, isNull, reason: 'sem marcar, não aceita');
      vm.toggle(true);
      await vm.accept();
      expect(server.accepted?.terms, '1.0.0');
      expect(coordinator.acceptedUser, isNotNull);
    });

    test('versão nova: mostra o que mudou', () async {
      final server = FakeTermsServer()..summary = 'Mudamos o prazo de guarda.';
      final vm = TermsAcceptanceViewModel(server: server, coordinator: FakeTermsCoordinator());
      await vm.load();
      expect(vm.title, 'Atualizamos nossos termos');
      expect(vm.changesSummary, 'Mudamos o prazo de guarda.');
    });
  });
}
