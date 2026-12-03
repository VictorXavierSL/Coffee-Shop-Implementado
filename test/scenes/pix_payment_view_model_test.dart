import 'dart:async';

import 'package:coffee_shop/scenes/pix_payment/pix_payment_coordinator.dart';
import 'package:coffee_shop/scenes/pix_payment/pix_payment_server.dart';
import 'package:coffee_shop/scenes/pix_payment/pix_payment_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

/// Relógio manual: os testes disparam os "segundos" com [FakeTimer.fire].
class FakeTimer implements Timer {
  FakeTimer(this._callback);
  final void Function() _callback;
  bool _active = true;

  void fire() {
    if (_active) _callback();
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}

PixCharge charge({
  PixStatus status = PixStatus.awaiting,
  int secondsLeft = 600,
  String code = '00020101021226...6304ABCD',
}) =>
    PixCharge(
      orderId: 'ord_7',
      status: status,
      amount: 14.9,
      code: code,
      qr: const QrMatrix(size: 2, rows: ['10', '01']),
      expiresAt: DateTime.utc(2026, 12, 3, 10, 10),
      secondsLeft: secondsLeft,
    );

Order orderWith(PaymentStatus status) => Order(
      id: 'ord_7',
      status: status == PaymentStatus.approved ? OrderStatus.placed : OrderStatus.notPaid,
      deliveryType: DeliveryType.pickUp,
      items: const [],
      summary: const PriceSummary(subtotal: 14.9, deliveryFee: 0, deliveryFeeOriginal: 0, discount: 0, total: 14.9),
      paymentMethod: PaymentMethod.pix,
      createdAt: DateTime(2026),
      estimatedMinutes: 5,
      payment: PaymentInfo(attemptId: 'pay_1', method: PaymentMethod.pix, status: status),
    );

class FakePixServer implements PixPaymentServer {
  PixCharge current = charge();
  PaymentStatus orderStatus = PaymentStatus.approved;
  bool copyWorks = true;
  final calls = <String>[];
  final copied = <String>[];
  ApiException? failSettle;

  @override
  Future<PixCharge> pix(String orderId) async {
    calls.add('get');
    return current;
  }

  @override
  Future<PixCharge> renew(String orderId) async {
    calls.add('renew');
    return current = charge(code: 'NOVO-CODIGO');
  }

  @override
  Future<PixCharge> cancel(String orderId) async {
    calls.add('cancel');
    return current = charge(status: PixStatus.cancelled, secondsLeft: 0);
  }

  @override
  Future<PixCharge> settleDemo(String orderId) async {
    calls.add('settle');
    final fail = failSettle;
    if (fail != null) throw fail;
    return current = charge(status: PixStatus.paid, secondsLeft: 0);
  }

  @override
  Future<Order> order(String orderId) async => orderWith(orderStatus);


  @override
  Future<bool> copy(String text) async {
    if (!copyWorks) return false;
    copied.add(text);
    return true;
  }
}

class FakePixCoordinator implements PixPaymentCoordinator {
  final events = <String>[];
  String? resultDestination = PaymentDestination.tracking;
  bool giveUpAnswer = true;

  @override
  Future<String?> showResult(Order order) async {
    events.add('result:${order.payment!.status.apiValue}');
    return resultDestination;
  }

  @override
  Future<bool> confirmGiveUp() async {
    events.add('confirm');
    return giveUpAnswer;
  }

  @override
  void exit(String? destination) => events.add('exit:$destination');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');
}

void main() {
  late FakePixServer server;
  late FakePixCoordinator coordinator;
  late FakeTimer clock;
  late List<FakeTimer> once;
  late PixPaymentViewModel vm;

  setUp(() {
    server = FakePixServer();
    coordinator = FakePixCoordinator();
    once = [];
    vm = PixPaymentViewModel(
      orderId: 'ord_7',
      server: server,
      coordinator: coordinator,
      periodic: (_, tick) => clock = FakeTimer(() => tick(clock)),
      once: (_, fire) {
        final t = FakeTimer(fire);
        once.add(t);
        return t;
      },
    );
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> seconds(int n) async {
    for (var i = 0; i < n; i++) {
      clock.fire();
      await settle();
    }
  }

  test('US1: mostra valor, código, QR, "Demonstração" e a contagem do servidor', () async {
    await vm.start();
    expect(vm.amountLabel, 'R\$ 14,90');
    expect(vm.charge!.code, startsWith('000201'));
    expect(vm.charge!.isDemo, isTrue);
    expect(vm.qr!.rows, ['10', '01']);
    expect(vm.isAwaiting, isTrue);
    expect(vm.timeLeftLabel, '10:00');
    await seconds(1);
    expect(vm.timeLeftLabel, '09:59');
  });

  test('a contagem recomeça pelo secondsLeft de cada consulta (o servidor manda)', () async {
    await vm.start();
    server.current = charge(secondsLeft: 300);
    await seconds(2); // a 2ª batida consulta
    expect(vm.secondsLeft, 300);
    expect(server.calls.where((c) => c == 'get'), hasLength(2));
  });

  test('pago → resultado aprovado e sai com o destino escolhido', () async {
    await vm.start();
    server.current = charge(status: PixStatus.paid, secondsLeft: 0);
    await seconds(2);
    await settle();
    expect(coordinator.events, ['result:approved', 'exit:${PaymentDestination.tracking}']);
  });

  test('negado → resultado recusado', () async {
    server.orderStatus = PaymentStatus.declined;
    coordinator.resultDestination = PaymentDestination.otherPayment;
    await vm.start();
    server.current = charge(status: PixStatus.declined, secondsLeft: 0);
    await seconds(2);
    await settle();
    expect(coordinator.events, ['result:declined', 'exit:${PaymentDestination.otherPayment}']);
  });

  test('"Copiar código" → "Código copiado!" por 2 s; copiar de novo reinicia', () async {
    await vm.start();
    await vm.copy();
    expect(server.copied, [vm.charge!.code], reason: 'o texto copiado é o código exibido (SC-001)');
    expect(vm.copyButton.label, 'Código copiado!');
    await vm.copy();
    expect(once.first.isActive, isFalse, reason: 'o aviso anterior é trocado');
    once.last.fire();
    expect(vm.copyButton.label, 'Copiar código');
  });

  test('falha ao copiar → mensagem e o código fica selecionável', () async {
    server.copyWorks = false;
    await vm.start();
    await vm.copy();
    expect(vm.copyFailed, isTrue);
    expect(coordinator.events.single, startsWith('message:Não foi possível copiar'));
  });

  test('US2: expirou → resultado "Gerar novo Pix" → código novo e contagem reiniciada', () async {
    server.orderStatus = PaymentStatus.expired;
    coordinator.resultDestination = PaymentDestination.renewPix;
    await vm.start();
    server.current = charge(status: PixStatus.expired, secondsLeft: 0);
    await seconds(2);
    await settle();
    expect(coordinator.events, ['result:expired']);
    expect(server.calls.last, 'renew');
    expect(vm.charge!.code, 'NOVO-CODIGO');
    expect(vm.isAwaiting, isTrue);
    expect(vm.secondsLeft, 600);
    await seconds(1);
    expect(vm.secondsLeft, 599, reason: 'o relógio voltou a correr');
  });

  test('US2: expirou → "Voltar ao carrinho" sai para o carrinho', () async {
    server.orderStatus = PaymentStatus.expired;
    coordinator.resultDestination = PaymentDestination.cart;
    await vm.start();
    server.current = charge(status: PixStatus.expired, secondsLeft: 0);
    await seconds(2);
    await settle();
    expect(coordinator.events, ['result:expired', 'exit:${PaymentDestination.cart}']);
  });

  test('US2: desistir pede confirmação; "Agora não" mantém o Pix; confirmar cancela e volta', () async {
    await vm.start();
    coordinator.giveUpAnswer = false;
    await vm.giveUp();
    expect(server.calls, isNot(contains('cancel')));

    coordinator.giveUpAnswer = true;
    await vm.giveUp();
    expect(server.calls.last, 'cancel');
    expect(coordinator.events, ['confirm', 'confirm', 'exit:${PaymentDestination.otherPayment}']);
  });

  test('US3: voltar ao app consulta na hora; a seta sai com o Pix ainda valendo', () async {
    await vm.start();
    server.current = charge(secondsLeft: 420);
    await vm.onResume();
    expect(vm.secondsLeft, 420);
    vm.leave();
    expect(coordinator.events, ['exit:null']);
  });

  test('atalho de demonstração: paga já; com o modo desligado, o botão some', () async {
    await vm.start();
    expect(vm.simulateButton, isNotNull);
    server.failSettle = const ApiException(statusCode: 403, code: 'demo_disabled', message: 'x');
    await vm.simulateNow();
    expect(vm.simulateButton, isNull);
    expect(coordinator.events.single, startsWith('message:'));
  });
}
