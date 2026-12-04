import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_user_detail_coordinator.dart';
import 'admin_user_detail_server.dart';

/// Ficha da conta (026 US2–US4, US6; 030 T007): só os dados de suporte (FR-002), o histórico de
/// ações de ADM e as ações. Suspender, reativar, análise e papéis pedem a senha a cada vez.
class AdminUserDetailViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminUserDetailViewModel({
    required this.userId,
    required this.courier,
    required AdminUserDetailServer server,
    required AdminUserDetailCoordinator coordinator,
  })  : _server = server,
        _coordinator = coordinator;

  final String userId;
  final bool courier;
  final AdminUserDetailServer _server;
  final AdminUserDetailCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const wrongPassword = 'Senha incorreta. Nada foi mudado.';

  AdminUserDetail? _user;
  bool _busy = false;
  AdminUserDetail? get user => _user;
  bool get isBusy => _busy;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminUsers, () => _server.load(userId, courier: courier), (AdminUserDetail u) {
      _user = u;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  /// Roda uma ação; [password] pede a senha antes. Mostra [done] quando dá certo.
  Future<void> _run(String done, Future<AdminUserDetail?> Function(String? password) action, {bool password = true}) async {
    String? pwd;
    if (password) {
      pwd = await _coordinator.askPassword();
      if (pwd == null || pwd.isEmpty) return;
    }
    _busy = true;
    notifyListeners();
    try {
      final after = await action(pwd);
      if (after != null) _user = after;
      _coordinator.showMessage(AppMessageFactory.success(done));
      if (after == null) await load();
    } on ApiException catch (e) {
      if (e.code == 'reauth_required') {
        _coordinator.showMessage(AppMessageFactory.error(wrongPassword));
      } else {
        handleAdminError(e);
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> sendPasswordReset() => _run('Código de recuperação enviado.', (_) async {
        await _server.sendPasswordReset(userId);
        return null;
      }, password: false);

  Future<void> unlock() => _run('Tentativas desbloqueadas.', (_) async {
        await _server.unlock(userId);
        return null;
      }, password: false);

  Future<void> suspend() async {
    final values = await _coordinator.editFields(
      title: 'Suspender conta',
      saveLabel: 'Suspender',
      fields: const [AdminField(key: 'reason', label: 'Motivo (o cliente vê no login)', maxLength: 250)],
    );
    final reason = values?['reason']?.trim();
    if (reason == null) return;
    if (reason.isEmpty) {
      _coordinator.showMessage(AppMessageFactory.error('Escreva o motivo da suspensão.'));
      return;
    }
    await _run('Conta suspensa.', (pwd) => _server.suspend(userId, reason, pwd!));
  }

  Future<void> reactivate() => _run('Conta reativada.', (pwd) => _server.reactivate(userId, pwd!));

  /// 030 T007: nota interna opcional (até 500), só o ADM vê.
  Future<void> startReview() async {
    final values = await _coordinator.editFields(
      title: 'Colocar em análise',
      saveLabel: 'Colocar em análise',
      fields: const [AdminField(key: 'note', label: 'Nota interna (opcional, só o ADM vê)', maxLength: 500)],
    );
    if (values == null) return;
    final note = values['note']?.trim();
    await _run('Conta em análise.', (pwd) => _server.startReview(userId, note == null || note.isEmpty ? null : note, pwd!));
  }

  Future<void> endReview() => _run('Análise encerrada.', (pwd) => _server.endReview(userId, pwd!));

  Future<void> setRole(AdminRole role) async {
    final ok = await _coordinator.confirm(
      title: role == AdminRole.client ? 'Voltar a cliente?' : 'Tornar ${role.label}?',
      message: 'As sessões desta conta serão encerradas.',
      confirmLabel: 'Confirmar',
    );
    if (!ok) return;
    await _run('Papel alterado para ${role.label}.', (pwd) async {
      final after = await _server.setRole(userId, role, pwd!);
      if (after.codeSent) {
        _coordinator.showMessage(AppMessageFactory.info('A conta não tinha senha: enviamos um código para ela criar a sua.'));
      }
      return after;
    });
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: courier ? 'Entregador' : 'Conta', onBack: _coordinator.close);

  List<StatusBadgeViewModel> get badges {
    final u = _user;
    if (u == null) return const [];
    return StatusBadgeFactory.forAccount(status: u.status.apiValue, role: u.role.apiValue, locked: u.locked);
  }

  static String _provider(String p) => switch (p) { 'google' => 'Google', 'apple' => 'Apple', _ => 'E-mail e senha' };

  List<SummaryRowViewModel> get dataRows {
    final u = _user;
    if (u == null) return const [];
    return [
      SummaryRowFactory.line(label: 'Nome', value: u.name),
      SummaryRowFactory.line(label: 'Usuário', value: '@${u.username}'),
      SummaryRowFactory.line(label: 'E-mail', value: u.email),
      SummaryRowFactory.line(label: 'Entra por', value: _provider(u.provider)),
      SummaryRowFactory.line(label: 'Criada em', value: AdminFormat.dateTime(u.createdAt)),
      SummaryRowFactory.line(label: 'Último acesso', value: u.lastLoginAt == null ? 'Nunca' : AdminFormat.dateTime(u.lastLoginAt!)),
      SummaryRowFactory.line(label: 'Papel', value: u.role.label),
      SummaryRowFactory.line(label: 'Pedidos', value: '${u.orders}'),
      if (u.statusReason != null) SummaryRowFactory.line(label: 'Motivo', value: u.statusReason!),
      if (u.reviewNote != null && u.status == AccountStatus.underReview) SummaryRowFactory.line(label: 'Nota da análise', value: u.reviewNote!),
      if (u.statusAt != null)
        SummaryRowFactory.line(label: 'Situação mudada', value: '${u.statusBy == null ? '' : '@${u.statusBy} '}em ${AdminFormat.dateTime(u.statusAt!)}'),
    ];
  }

  List<SummaryRowViewModel> get counterRows {
    final c = _user?.counters;
    if (c == null) return const [];
    return [
      SummaryRowFactory.line(label: 'Entregas em andamento', value: '${c.inProgress} de 3'),
      SummaryRowFactory.line(label: 'Concluídas hoje', value: '${c.deliveredToday}'),
      SummaryRowFactory.line(label: '"Cliente ausente" em 30 dias', value: '${c.absent30d}'),
    ];
  }

  List<SummaryRowViewModel> get historyRows => [
        for (final h in _user?.history ?? const <AdminUserEvent>[])
          SummaryRowFactory.line(
              label: AdminFormat.action(h.action), value: '${h.adminUsername == null ? '' : '@${h.adminUsername} '}${AdminFormat.dateTime(h.createdAt)}'),
      ];

  /// Ações permitidas pela situação e pelo papel.
  List<ActionButtonViewModel> get actions {
    final u = _user;
    if (u == null) return const [];
    ActionButtonViewModel b(String label, VoidCallback onTap) => ActionButtonFactory.outline(label: label, onPressed: _busy ? null : onTap);
    final isAdmin = u.role == AdminRole.admin;
    return [
      if (u.hasPassword || u.role != AdminRole.client) b('Enviar recuperação de senha', sendPasswordReset),
      if (u.locked) b('Desbloquear tentativas', unlock),
      if (!isAdmin && u.status == AccountStatus.active) b('Suspender', suspend),
      if (u.status == AccountStatus.suspended) b('Reativar', reactivate),
      if (!isAdmin && u.status == AccountStatus.active) b('Colocar em análise', startReview),
      if (u.status == AccountStatus.underReview) b('Encerrar análise', endReview),
      if (u.role == AdminRole.client) b('Tornar ADM', () => setRole(AdminRole.admin)),
      if (u.role == AdminRole.client) b('Tornar entregador', () => setRole(AdminRole.courier)),
      if (isAdmin) b('Remover ADM', () => setRole(AdminRole.client)),
      if (u.role == AdminRole.courier) b('Remover entregador', () => setRole(AdminRole.client)),
    ];
  }
}
