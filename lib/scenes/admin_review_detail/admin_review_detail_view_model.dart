import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_review_detail_coordinator.dart';
import 'admin_review_detail_server.dart';

/// Detalhe de um pedido da fila de revisão (025 US4, cenários 2 a 6): itens, valores, endereço,
/// as marcações do cliente e do entregador, e as decisões permitidas para o motivo, sempre com
/// nota (1 a 250). A primeira decisão vale; a segunda vê quem decidiu e quando.
class AdminReviewDetailViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminReviewDetailViewModel({
    required this.orderId,
    required AdminReviewDetailServer server,
    required AdminReviewDetailCoordinator coordinator,
  })  : _server = server,
        _coordinator = coordinator;

  final String orderId;
  final AdminReviewDetailServer _server;
  final AdminReviewDetailCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const leftQueue = 'Este pedido saiu da fila: a regra automática da entrega já o encerrou.';

  ReviewDetail? _detail;
  bool _deciding = false;
  ReviewDetail? get detail => _detail;
  bool get isDeciding => _deciding;

  /// Pedido que saiu da fila (404) não vira a inter tela genérica: aviso próprio e volta.
  Future<ReviewDetail?> _fetch() async {
    try {
      return await _server.review(orderId);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminReviews, _fetch, (ReviewDetail? d) {
      if (d == null) {
        _coordinator.showMessage(AppMessageFactory.info(leftQueue));
        _coordinator.close();
        return;
      }
      _detail = d;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  static String decisionLabel(String decision) => switch (decision) {
        'confirm_delivery' => 'Entrega confirmada',
        'not_delivered' => 'Não entregue',
        'keep_cancellation' => 'Manter cancelamento',
        'refund_all' => 'Estornar tudo',
        'complete_now' => 'Concluir agora',
        'wait_retry' => 'Aguardar nova tentativa',
        'cancel_refund' => 'Cancelar com reembolso', // 028: cliente ausente
        _ => decision,
      };

  /// O que cada decisão faz, mostrado na janela da nota.
  static String decisionEffect(String decision) => switch (decision) {
        'confirm_delivery' => 'O pedido fica concluído.',
        'not_delivered' => 'O pedido é cancelado com estorno integral, inclusive a taxa de entrega.',
        'keep_cancellation' => 'O cancelamento fica como está, com a taxa configurada.',
        'refund_all' => 'Devolve tudo, inclusive a taxa retida e a de entrega.',
        'complete_now' => 'Conclui agora, sem esperar o prazo de 1 hora.',
        'wait_retry' => 'O entregador tenta de novo; o pedido volta a "Saiu para entrega".',
        'cancel_refund' => 'Cancela com a política de cancelamento: a taxa de entrega fica com a loja.',
        _ => '',
      };

  /// "Este pedido já foi revisado por @admin2 às 14:30." (edge case de dois ADM).
  static String alreadyDecided(ApiException e) {
    final by = e.details?['decidedBy'] as String?;
    final at = DateTime.tryParse('${e.details?['decidedAt']}');
    return 'Este pedido já foi revisado${by == null ? '' : ' por @$by'}${at == null ? '' : ' às ${AdminFormat.hhmm(at)}'}.';
  }

  Future<void> decide(String decision) async {
    final values = await _coordinator.editFields(
      title: decisionLabel(decision),
      saveLabel: 'Confirmar',
      fields: [AdminField(key: 'note', label: 'Nota (obrigatória)', hint: decisionEffect(decision), maxLength: 250)],
    );
    final note = values?['note']?.trim();
    if (note == null) return;
    if (note.isEmpty) {
      _coordinator.showMessage(AppMessageFactory.error('Escreva uma nota para a decisão.'));
      return;
    }
    _deciding = true;
    notifyListeners();
    try {
      _detail = await _server.decide(orderId, decision, note);
      _coordinator.showMessage(AppMessageFactory.success('Decisão salva: ${decisionLabel(decision)}.'));
    } on ApiException catch (e) {
      if (e.code == 'review_already_decided') {
        _coordinator.showMessage(AppMessageFactory.info(alreadyDecided(e)));
        await load();
      } else if (e.statusCode == 404) {
        _coordinator.showMessage(AppMessageFactory.info(leftQueue));
        _coordinator.close();
      } else {
        handleAdminError(e);
      }
    } finally {
      _deciding = false;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Revisão ${AdminFormat.orderNumber(orderId)}', onBack: _coordinator.close);

  /// 029: atalho para ler a conversa do pedido (auditado).
  ActionButtonViewModel get chatButton =>
      ActionButtonFactory.outline(label: 'Ver chat do pedido', onPressed: () => _coordinator.openChat(orderId));

  List<SummaryRowViewModel> get headerRows {
    final d = _detail;
    if (d == null) return const [];
    return [
      SummaryRowFactory.line(label: 'Motivo', value: ReviewQueueTileFactory.reasonLabel(d.reason)),
      SummaryRowFactory.line(label: 'Na fila desde', value: AdminFormat.dateTime(d.enteredAt)),
      SummaryRowFactory.line(label: 'Cliente', value: d.customerName),
      if (d.order != null) SummaryRowFactory.line(label: 'Etapa', value: AdminFormat.status(d.order!.status)),
    ];
  }

  /// Marcações do cliente e do entregador com data e hora (cenário 2). Só o ADM vê a do entregador.
  List<SummaryRowViewModel> get markRows {
    final d = _detail;
    if (d == null) return const [];
    return [
      SummaryRowFactory.line(
          label: 'Cliente', value: d.customerConfirmedAt == null ? 'Não confirmou' : 'Recebi meu café · ${AdminFormat.dateTime(d.customerConfirmedAt!)}'),
      SummaryRowFactory.line(label: 'Entregador', value: d.courierMark == null ? 'Sem marcação' : AdminFormat.courierMark(d.courierMark!)),
    ];
  }

  List<SummaryRowViewModel> get itemRows => [
        for (final l in _detail?.order?.items ?? const <OrderLine>[])
          SummaryRowFactory.line(label: '${l.quantity}× ${l.name} (${l.size})', value: Formatters.money(l.total)),
      ];

  List<SummaryRowViewModel> get valueRows {
    final o = _detail?.order;
    if (o == null) return const [];
    final s = o.summary;
    return [
      SummaryRowFactory.line(label: 'Subtotal', value: Formatters.money(s.subtotal)),
      SummaryRowFactory.line(label: 'Entrega', value: Formatters.money(s.deliveryFee)),
      if (s.discount > 0) SummaryRowFactory.line(label: s.discountLabel ?? 'Desconto', value: '− ${Formatters.money(s.discount)}'),
      SummaryRowFactory.total(label: 'Total', value: Formatters.money(s.total)),
      if (o.address != null) SummaryRowFactory.line(label: 'Endereço', value: o.address!.line),
    ];
  }

  /// Decisão já tomada: o quê, a nota, quem e quando.
  List<SummaryRowViewModel> get decisionRows {
    final d = _detail;
    if (d == null || !d.isDecided) return const [];
    return [
      SummaryRowFactory.line(label: 'Decisão', value: decisionLabel(d.decision ?? '')),
      if (d.note != null) SummaryRowFactory.line(label: 'Nota', value: d.note!),
      SummaryRowFactory.line(
          label: 'Por', value: '${d.decidedBy == null ? '' : '@${d.decidedBy} '}às ${AdminFormat.dateTime(d.decidedAt!)}'),
    ];
  }

  List<ActionButtonViewModel> get decisionButtons {
    final d = _detail;
    if (d == null || d.isDecided) return const [];
    return [
      for (final (i, decision) in d.decisions.indexed)
        i == 0
            ? ActionButtonFactory.primary(label: decisionLabel(decision), onPressed: _deciding ? null : () => decide(decision))
            : ActionButtonFactory.outline(label: decisionLabel(decision), onPressed: _deciding ? null : () => decide(decision)),
    ];
  }
}
