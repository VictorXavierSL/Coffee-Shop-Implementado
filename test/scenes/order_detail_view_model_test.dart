import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coffee_shop/app/file_saver.dart';
import 'package:coffee_shop/scenes/order_detail/order_detail_coordinator.dart';
import 'package:coffee_shop/scenes/order_detail/order_detail_server.dart';
import 'package:coffee_shop/scenes/order_detail/order_detail_view_model.dart';

Json _order(String status,
        {bool doorSeen = false, String? notice, Json? cancellation, Json? invoice, String paymentStatus = 'approved'}) =>
    {
      'id': 'ord_1',
      'status': status,
      'deliveryType': 'deliver',
      'address': {'title': 'Casa', 'line': 'Quadra 104 Norte'},
      'paymentMethod': 'credit',
      'items': [
        {'productId': 'p', 'name': 'Caffe Mocha', 'size': 'M', 'quantity': 2, 'unitPrice': 14.9, 'sizeMl': 250},
      ],
      'summary': {'subtotal': 29.8, 'deliveryFeeOriginal': 7, 'deliveryFee': 5, 'discount': 2, 'total': 34.8},
      'createdAt': '2026-12-03T10:00:00Z',
      'estimatedMinutes': 10,
      'courier': null,
      'payment': {'attemptId': 'a', 'method': 'credit', 'status': paymentStatus, 'reason': null, 'cardBrand': 'visa', 'cardLast4': '4242'},
      'delivery': {'atDoorAt': null, 'doorSeen': doorSeen, 'customerConfirmed': false, 'courierDelivered': false, 'notice': notice},
      'cancellation': cancellation,
      'invoice': invoice,
    };

class _Server implements OrderDetailServer {
  Json current = _order('preparing');
  int doorSeenCalls = 0;
  bool failNext = false;

  @override
  Future<Order> order(String id) async {
    if (failNext) {
      failNext = false;
      throw const ApiException(statusCode: 503, code: 'server_unavailable', message: 'x');
    }
    return Order.fromJson(current);
  }

  @override
  Future<Order> confirmReceived(String id) async {
    current = _order('delivered');
    return Order.fromJson(current);
  }

  @override
  Future<void> markDoorSeen(String id) async => doorSeenCalls++;

  Json quote = {'allowed': true, 'reason': null, 'refundAmount': 26.82, 'retainedDeliveryFee': 5, 'retainedCancellationFee': 2.98, 'feePercent': 10};
  final refundKeys = <String>[];
  String refundStatus = 'available';

  Json _cancelled(String status) => _order('cancelled', cancellation: {
        'reason': 'customer',
        'cancelledAt': '2026-12-03T11:00:00Z',
        'refund': {'status': status, 'amount': 26.82, 'retainedDeliveryFee': 5, 'retainedCancellationFee': 2.98, 'method': 'credit', 'cardLast4': '4242'},
      });

  @override
  Future<CancellationQuote> cancellationQuote(String id) async => CancellationQuote.fromJson(quote);

  @override
  Future<Order> cancel(String id) async => Order.fromJson(current = _cancelled('processing'));

  @override
  Future<Order> requestRefund(String id, String idempotencyKey) async {
    refundKeys.add(idempotencyKey);
    return Order.fromJson(current = _cancelled(refundStatus));
  }

  @override
  String newIdempotencyKey() => 'key-${refundKeys.length}';

  ApiException? downloadError;
  final downloads = <String>[];

  Future<DownloadedFile> _file(String kind, String type) async {
    downloads.add(kind);
    final e = downloadError;
    if (e != null) {
      downloadError = null;
      throw e;
    }
    return DownloadedFile(bytes: '%PDF-'.codeUnits, contentType: type, fileName: '$kind-ord_1');
  }

  @override
  Future<DownloadedFile> receipt(String id) => _file('receipt', 'application/pdf');
  @override
  Future<DownloadedFile> invoicePdf(String id) => _file('pdf', 'application/pdf');
  @override
  Future<DownloadedFile> invoiceXml(String id) => _file('xml', 'application/xml');
}

class _Saver implements FileSaver {
  final saved = <String>[];
  @override
  Future<void> save(DownloadedFile file) async => saved.add(file.fileName);
}

const _issued = {
  'status': 'issued',
  'number': 1,
  'series': 1,
  'accessKey': '17261299999999000191650010000000011000079197',
  'issuedAt': '2026-12-03T10:00:01Z',
  'cancelledAt': null,
};

class _Coordinator implements OrderDetailCoordinator {
  final messages = <String>[];
  @override
  void goToHome() {}
  @override
  Future<void> openMap(String orderId) async {}
  @override
  void showMessage(AppMessageViewModel message) => messages.add(message.text);
  @override
  void sessionExpired() {}
  bool answer = true;
  int confirms = 0;
  @override
  Future<bool> confirmCancel(String message) async {
    confirms++;
    return answer;
  }

  @override
  void openPolicies() {}
  @override
  void backToMenu() {}
  int ratings = 0;
  @override
  Future<void> openRating(String orderId) async => ratings++;
  @override
  Future<void> openChat(String orderId) async {}
}

void main() {
  test('019: convite só no pedido recebido com algo sem avaliar', () async {
    final s = _Server();
    final c = _Coordinator();
    final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: c);
    await v.load();
    expect((v.canRate, v.showRateInvite), (false, false));
    s.current = {
      ..._order('delivered'),
      'rating': {'orderRated': false, 'rating': null, 'pendingProductIds': ['p']},
    };
    await v.refresh();
    expect((v.canRate, v.showRateInvite, v.rateButton.label), (true, true, 'Avaliar pedido'));
    await v.openRating();
    expect(c.ratings, 1);
    s.current = {
      ..._order('delivered'),
      'rating': {'orderRated': true, 'rating': null, 'pendingProductIds': const []},
    };
    await v.refresh();
    expect((v.canRate, v.showRateInvite), (true, false));
    v.dispose();
  });

  test('barras, itens com ml, resumo e cartão', () async {
    final s = _Server();
    final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());
    await v.load();
    expect(v.progress!.currentLabel, 'Preparação');
    expect(v.items.single.sizeLabel, 'M · 250 ml');
    expect(v.paymentLabel, 'Visa •••• 4242');
    expect((v.canTrack, v.canConfirmReceived), (true, false));
    v.dispose();
  });

  test('na porta: animação uma vez, door-seen e "Recebi meu café"', () async {
    final s = _Server()..current = _order('at_door');
    final c = _Coordinator();
    final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: c);
    await v.load();
    expect((v.showDoor, s.doorSeenCalls), (true, 1));
    v.doorFinished();
    await v.refresh();
    expect((v.showDoor, s.doorSeenCalls), (false, 1));
    await v.confirmReceived();
    expect(v.order!.status, OrderStatus.delivered);
    expect(c.messages, isNotEmpty);
    v.dispose();
  });

  test('falha na atualização mantém o status com o aviso; recusa mostra a política', () async {
    final s = _Server();
    final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());
    await v.load();
    s.failNext = true;
    await v.refresh();
    expect((v.updateError, v.order!.status), (OrderDetailViewModel.updateFailed, OrderStatus.preparing));
    s.current = _order('cancelled', cancellation: {'reason': 'refused', 'cancelledAt': '2026-12-03T11:00:00Z', 'refund': null});
    await v.refresh();
    expect(v.statusMessage, 'Pedido recusado. Consulte nossas políticas de reembolso.');
    expect(v.progress, isNull);
    v.dispose();
  });

  test('017: botão só nas etapas permitidas; manter não cancela; cancelar mostra a tela', () async {
    final s = _Server();
    final c = _Coordinator()..answer = false;
    final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: c);
    await v.load();
    expect(v.canCancel, isTrue);
    await v.cancelOrder();
    expect((c.confirms, v.order!.status, v.showCancelled), (1, OrderStatus.preparing, false));
    c.answer = true;
    await v.cancelOrder();
    expect((v.order!.status, v.showCancelled, v.refundLabel), (OrderStatus.cancelled, true, 'Processando o cancelamento…'));
    v.closeCancelled();
    expect((v.showCancelled, v.canCancel, v.statusMessage), (false, false, 'Cancelado por você'));
    s.quote = {...s.quote, 'allowed': false, 'reason': 'already_out'};
    s.current = _order('on_the_way');
    await v.refresh();
    expect(v.canCancel, isFalse);
    v.dispose();
  });

  test('017: reembolso com a mesma chave ao tentar de novo', () async {
    final s = _Server()..current = _order('preparing');
    final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());
    await v.load();
    await v.cancelOrder();
    s.current = s._cancelled('available');
    await v.refresh();
    expect((v.canRequestRefund, v.refundButton.label), (true, 'Solicitar reembolso de R\$ 26,82'));
    s.refundStatus = 'failed';
    await v.requestRefund();
    expect(v.refundButton.label, 'Tentar de novo');
    s.refundStatus = 'refunded';
    await v.requestRefund();
    expect((v.refundLabel, s.refundKeys.toSet().length), ('Reembolsado: R\$ 26,82', 1));
    v.dispose();
  });

  group('018: comprovante e nota', () {
    test('aprovado: baixa o comprovante e, com a nota emitida, PDF e XML', () async {
      final s = _Server()..current = _order('preparing', invoice: _issued);
      final saver = _Saver();
      final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator(), fileSaver: saver);
      await v.load();
      expect((v.hasDocuments, v.invoiceStatusLabel), (true, 'Emitida (demonstração)'));
      await v.download(DocumentKind.receipt);
      v.toggleInvoice();
      expect(v.invoiceOpen, isTrue);
      await v.download(DocumentKind.invoicePdf);
      await v.download(DocumentKind.invoiceXml);
      expect(saver.saved, ['receipt-ord_1', 'pdf-ord_1', 'xml-ord_1']);
      expect((v.downloading, v.downloadError), (null, null));
      v.dispose();
    });

    test('recusado: sem botões', () async {
      final s = _Server()..current = _order('not_paid', paymentStatus: 'declined');
      final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator(), fileSaver: _Saver());
      await v.load();
      expect(v.hasDocuments, isFalse);
      v.dispose();
    });

    test('nota em processamento: PDF e XML desativados', () async {
      final s = _Server()..current = _order('placed', invoice: {..._issued, 'status': 'processing', 'number': null, 'accessKey': null});
      final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator(), fileSaver: _Saver());
      await v.load();
      expect(v.invoiceStatusLabel, 'Em processamento (demonstração)');
      expect((v.invoicePdfButton.isEnabled, v.invoiceXmlButton.isEnabled, v.receiptButton.isEnabled), (false, false, true));
      v.dispose();
    });

    test('cancelada: situação e arquivos continuam disponíveis', () async {
      final s = _Server()
        ..current = _order('cancelled',
            invoice: {..._issued, 'status': 'cancelled', 'cancelledAt': '2026-12-03T11:00:00Z'},
            cancellation: {'reason': 'customer', 'cancelledAt': '2026-12-03T11:00:00Z', 'refund': null});
      final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator(), fileSaver: _Saver());
      await v.load();
      expect((v.hasDocuments, v.invoiceStatusLabel, v.invoicePdfButton.isEnabled), (true, 'Cancelada (demonstração)', true));
      v.dispose();
    });

    test('falha: mensagem curta e "Tentar de novo" baixa o mesmo arquivo', () async {
      final s = _Server()..current = _order('preparing', invoice: _issued);
      final saver = _Saver();
      final v = OrderDetailViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator(), fileSaver: saver);
      await v.load();
      s.downloadError = ApiException.timeout;
      await v.download(DocumentKind.invoiceXml);
      expect((v.failedDownload, v.downloadError, saver.saved.length), (DocumentKind.invoiceXml, OrderDetailViewModel.downloadFailed, 0));
      await v.retryDownload();
      expect((v.failedDownload, saver.saved.join()), (null, 'xml-ord_1'));
      s.downloadError = const ApiException(statusCode: 409, code: 'invoice_not_ready', message: 'x');
      await v.download(DocumentKind.invoicePdf);
      expect(v.downloadError, OrderDetailViewModel.invoiceNotReady);
      v.dispose();
    });
  });
}
