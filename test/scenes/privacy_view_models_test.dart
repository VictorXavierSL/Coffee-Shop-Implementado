import 'dart:convert';

import 'package:coffee_shop/app/file_saver.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/account_deletion/account_deletion_coordinator.dart';
import 'package:coffee_shop/scenes/account_deletion/account_deletion_server.dart';
import 'package:coffee_shop/scenes/account_deletion/account_deletion_view_model.dart';
import 'package:coffee_shop/scenes/data_export/data_export_coordinator.dart';
import 'package:coffee_shop/scenes/data_export/data_export_server.dart';
import 'package:coffee_shop/scenes/data_export/data_export_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Saver implements FileSaver {
  final files = <DownloadedFile>[];
  @override
  Future<void> save(DownloadedFile file) async => files.add(file);
}

class _ExportCoordinator implements DataExportCoordinator {
  final events = <String>[];
  @override
  void close() => events.add('close');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
  @override
  void sessionExpired() => events.add('session_expired');
}

class _DeletionServer extends DefaultAccountDeletionServer {
  _DeletionServer({required super.privacy, required this.auth});
  final AuthRepository auth;
  var forgot = false;
  @override
  Future<void> forgetLocally() async {
    forgot = true;
    auth.clearSession();
  }
}

class _DeletionCoordinator implements AccountDeletionCoordinator {
  final events = <String>[];
  @override
  Future<bool> confirmFinal() async => true;
  @override
  void deleted() => events.add('deleted');
  @override
  void close() => events.add('close');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
  @override
  void sessionExpired() => events.add('session_expired');
}

/// 021-B T082: contra o simulador (mesmas regras do servidor).
void main() {
  tearDown(InterScreenEnvironment.reset);

  late AuthorizedApiClient api;
  late AuthRepository auth;

  Future<void> login(String id) async {
    final session = InMemorySessionStore();
    api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    auth = AuthRepository(api: api, sessionStore: session);
    await auth.login(identifier: id, password: '123456');
  }

  test('baixar meus dados: senha errada no campo; certa salva o JSON; de novo, aviso do limite', () async {
    await login('ana@coffee.dev');
    final saver = _Saver();
    final coordinator = _ExportCoordinator();
    final vm = DataExportViewModel(
      server: DefaultDataExportServer(auth: auth, privacy: PrivacyRepository(api: api), saver: saver),
      coordinator: coordinator,
    );
    expect(vm.needsPassword, isTrue);
    await vm.export();
    expect(vm.passwordField.errorText, 'Digite a sua senha');
    vm.onPassword('errada123');
    await vm.export();
    expect(vm.passwordField.errorText, DataExportViewModel.wrongPassword);
    vm.onPassword('123456');
    await vm.export();
    expect(saver.files.single.fileName, matches(RegExp(r'^meus-dados-\d{4}-\d{2}-\d{2}\.json$')));
    final json = jsonDecode(utf8.decode(saver.files.single.bytes)) as Map;
    expect((json['perfil'] as Map)['usuario'], 'ana');
    expect(coordinator.events, containsAll(['message:${DataExportViewModel.done}', 'close']));
    await vm.export();
    expect(coordinator.events.last, startsWith('message:Você já baixou seus dados há pouco'));
  });

  test('excluir conta: prévia, senha errada no campo, exclusão volta ao login', () async {
    await login('ana@coffee.dev');
    final server = _DeletionServer(privacy: PrivacyRepository(api: api), auth: auth);
    final coordinator = _DeletionCoordinator();
    final vm = AccountDeletionViewModel(server: server, coordinator: coordinator);
    await vm.load();
    final p = vm.preview!;
    expect(p.deletes, isNotEmpty);
    expect(p.confirmWithPassword, isTrue);
    if (p.orderInProgress) {
      expect(vm.canDelete, isFalse);
      return; // a Ana do seed tem pedido em andamento: o botão fica desligado
    }
    vm.onSecret('errada123');
    if (p.refundAvailable != null) vm.onAcceptRefundLoss(true);
    await vm.delete();
    expect(vm.secretField.errorText, AccountDeletionViewModel.wrongPassword);
    vm.onSecret('123456');
    await vm.delete();
    expect(server.forgot, isTrue);
    expect(coordinator.events, contains('deleted'));
  });

  test('excluir conta Google/Apple: confirma digitando EXCLUIR', () async {
    final session = InMemorySessionStore();
    api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    auth = AuthRepository(api: api, sessionStore: session);
    await auth.external(AuthProvider.apple);
    final server = _DeletionServer(privacy: PrivacyRepository(api: api), auth: auth);
    final coordinator = _DeletionCoordinator();
    final vm = AccountDeletionViewModel(server: server, coordinator: coordinator);
    await vm.load();
    expect(vm.preview!.confirmWithPassword, isFalse);
    vm.onSecret('apagar');
    await vm.delete();
    expect(vm.secretField.errorText, AccountDeletionViewModel.wrongWord);
    vm.onSecret('  EXCLUIR ');
    await vm.delete();
    expect(coordinator.events, contains('deleted'));
  });
}
