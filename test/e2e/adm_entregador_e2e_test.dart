@Tags(['e2e'])
library;

import 'package:coffee_shop/app/inter_screens/forced_inter_screen_host.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/compra.dart';
import 'support/ids.dart';
import 'support/passos.dart';
import 'support/servidor.dart';

/// 009 T021: fluxos do Painel de ADM, do entregador e do chat (024–030) de ponta a ponta.
void main() {
  Future<ApiException> falha(Future<void> Function() fn) async {
    try {
      await fn();
    } on ApiException catch (e) {
      return e;
    }
    fail('era para falhar');
  }

  /// Pedido pago da Ana até "aguardando entregador".
  Future<Order> prontoParaEntregar(Aparelho cliente, Aparelho adm) async {
    final p = await pedidoPago(cliente);
    var o = p;
    while (o.status != OrderStatus.awaitingCourier) {
      o = await adm.admin.advance(p.id);
    }
    return o;
  }

  Future<CourierDelivery> marcar(Aparelho entregador, String id, CourierMarkKind kind) =>
      entregador.courier.mark(id, markId: uuid(), kind: kind, at: DateTime.now().toUtc());

  /// Entregador pega a entrega, inicia a viagem e chega à porta.
  Future<void> ateAPorta(Aparelho entregador, String id) async {
    await entregador.courier.take(id);
    await entregador.courier.startTrip();
    await marcar(entregador, id, CourierMarkKind.arrived);
  }

  Future<String> idDe(Aparelho adm, String usuario) async =>
      (await adm.adminPeople.users(q: usuario)).items.firstWhere((u) => u.username == usuario).id;

  group('ADM e entregador', () {
    fluxo('ADM entra só com senha e nunca é lembrado', () async {
      final adm = Aparelho();
      await passo('entrar como ADM', () async => expect((await adm.entrar('admin')).user.name, isNotEmpty));
      await passo('o início do painel mostra os índices', () async => expect(await adm.admin.dashboard(), isNotNull));
      await passo('fechar e abrir: o aparelho não lembra a conta de equipe', () async {
        adm.abrir();
        try {
          expect(await adm.auth.remembered(), isNull);
        } on ApiException catch (e) {
          expect(e.code, 'staff_password_only');
        }
      });
      await passo('cliente não abre rota de ADM', () async {
        final c = Aparelho();
        await c.entrar('ana');
        final e = await falha(() => c.admin.dashboard());
        expect((e.statusCode, e.code), (403, 'forbidden'));
      });
    });

    fluxo('aba Demonstração: inter tela forçada para todos, menos o ADM', () async {
      final adm = Aparelho();
      final cliente = Aparelho();
      await passo('entrar (ADM e Ana)', () async {
        await adm.entrar('admin');
        await cliente.entrar('ana');
      });
      await passo('a aba Demonstração está ligada', () async => expect((await adm.admin.demoInfo()).enabled, isTrue));
      await passo('forçar "fora do ar"', () => adm.admin.forceInterScreen('server_down'));
      await passo('a Ana recebe a inter tela na próxima consulta', () async {
        final r = await cliente.notifications.unreadSummary();
        expect(r.demoInterScreen, 'server_down');
        expect(ForcedInterScreens.spec(r.demoInterScreen!)?.kind, InterScreenKind.serverDown);
      });
    });

    fluxo('suspender e reativar uma conta', () async {
      final adm = Aparelho();
      await passo('entrar como ADM', () => adm.entrar('admin'));
      final id = await passo('achar o Davi', () => idDe(adm, 'davi'));
      await passo('suspender com motivo (pede a senha)', () async {
        final u = await adm.adminPeople.suspend(id, 'Teste da esteira', password: senhaDemo);
        expect(u.status, AccountStatus.suspended);
      });
      await passo('o Davi vê a tela de perfil bloqueado com o motivo', () async {
        final e = await falha(() => Aparelho().entrar('davi'));
        expect((e.statusCode, e.code), (403, 'account_suspended'));
      });
      await passo('reativar', () async => expect((await adm.adminPeople.reactivate(id, password: senhaDemo)).status, AccountStatus.active));
      await passo('o Davi entra de novo', () => Aparelho().entrar('davi'));
    });

    fluxo('colocar e encerrar a análise', () async {
      final adm = Aparelho();
      await passo('entrar como ADM', () => adm.entrar('admin'));
      final id = await passo('achar o Davi', () => idDe(adm, 'davi'));
      await passo('colocar em análise', () => adm.adminPeople.startReview(id, note: 'Conferir cupons', password: senhaDemo));
      await passo('o Davi vê a tela de perfil em análise', () async {
        final e = await falha(() => Aparelho().entrar('davi'));
        expect((e.statusCode, e.code), (403, 'account_under_review'));
      });
      await passo('encerrar a análise', () => adm.adminPeople.endReview(id, password: senhaDemo));
      await passo('o Davi entra de novo', () => Aparelho().entrar('davi'));
    });

    fluxo('telas de perfil em análise e bloqueado (contas do seed)', () async {
      await passo('cliente_analise → em análise', () async {
        final e = await falha(() => Aparelho().entrar('cliente_analise'));
        expect(e.code, 'account_under_review');
      });
      await passo('cliente_bloqueado → bloqueado com o motivo', () async {
        final e = await falha(() => Aparelho().entrar('cliente_bloqueado'));
        expect(e.code, 'account_suspended');
        expect(e.details.toString(), contains('Uso indevido de cupons'));
      });
    });

    fluxo('dashboard e status do servidor', () async {
      final adm = Aparelho();
      await passo('entrar como ADM', () => adm.entrar('admin'));
      await passo('dashboard de hoje', () async {
        final s = await adm.adminMonitoring.summary(const DashboardPeriod(DashboardPeriodKind.today));
        expect(s.orders, greaterThanOrEqualTo(0));
        // A receita já é o valor pago (com o desconto aplicado e as taxas retidas dentro dela).
        expect(s.profit, closeTo(s.revenue - s.refunds - s.cost, 0.001));
      });
      await passo('status do servidor com a versão do contrato', () async {
        expect((await adm.adminMonitoring.status()).contractVersion, '1.6.0');
      });
    });

    fluxo('entrega pelo entregador: "Cliente recebeu"', () async {
      final cliente = Aparelho();
      final adm = Aparelho();
      final entregador = Aparelho();
      await passo('entrar (Ana, ADM e entregador)', () async {
        await cliente.entrar('ana');
        await adm.entrar('admin');
        await entregador.entrar('entregador');
      });
      final pedido = await passo('pedido pronto esperando entregador', () => prontoParaEntregar(cliente, adm));
      await passo('a entrega aparece em Disponíveis', () async {
        expect((await entregador.courier.available()).map((d) => d.orderId), contains(pedido.id));
      });
      await passo('pegar, iniciar a viagem e chegar', () => ateAPorta(entregador, pedido.id));
      await passo('o cliente vê "na porta"', () async => expect((await cliente.orders.order(pedido.id)).status, OrderStatus.atDoor));
      await passo('"Recebi" do cliente e "Cliente recebeu" do entregador → concluído', () async {
        await cliente.orders.confirmReceived(pedido.id);
        await marcar(entregador, pedido.id, CourierMarkKind.received);
        expect((await cliente.orders.order(pedido.id)).status, OrderStatus.completed);
      });
    });

    fluxo('"Cliente ausente" vai à revisão e o ADM pede nova tentativa', () async {
      final cliente = Aparelho();
      final adm = Aparelho();
      final entregador = Aparelho();
      await passo('entrar (Ana, ADM e entregador)', () async {
        await cliente.entrar('ana');
        await adm.entrar('admin');
        await entregador.entrar('entregador');
      });
      final pedido = await passo('pedido na porta', () async {
        final p = await prontoParaEntregar(cliente, adm);
        await ateAPorta(entregador, p.id);
        return p;
      });
      await passo('"Cliente ausente": não cancela, vai à fila', () async {
        await marcar(entregador, pedido.id, CourierMarkKind.absent);
        expect((await cliente.orders.order(pedido.id)).status, isNot(OrderStatus.cancelled));
        final fila = await adm.adminOperation.reviews();
        expect(fila.firstWhere((r) => r.orderId == pedido.id).reason, 'absent');
      });
      await passo('ADM decide "esperar nova tentativa" com nota', () async {
        final d = await adm.adminOperation.decide(pedido.id, 'wait_retry', 'Cliente pediu para voltar');
        expect(d.decision, 'wait_retry');
      });
      await passo('a entrega volta para "saiu para entrega", sem a marcação', () async {
        final minha = (await entregador.courier.deliveries()).firstWhere((d) => d.orderId == pedido.id);
        expect(minha.status, OrderStatus.onTheWay);
        expect(minha.mark, isNull);
      });
      await passo('nova tentativa: "Cheguei" e "Cliente recebeu"', () async {
        await marcar(entregador, pedido.id, CourierMarkKind.arrived);
        await cliente.orders.confirmReceived(pedido.id);
        await marcar(entregador, pedido.id, CourierMarkKind.received);
        expect((await cliente.orders.order(pedido.id)).status, OrderStatus.completed);
      });
    });

    fluxo('"Recusado" na porta', () async {
      final cliente = Aparelho();
      final adm = Aparelho();
      final entregador = Aparelho();
      await passo('entrar (Ana, ADM e entregador)', () async {
        await cliente.entrar('ana');
        await adm.entrar('admin');
        await entregador.entrar('entregador');
      });
      final pedido = await passo('pedido na porta', () async {
        final p = await prontoParaEntregar(cliente, adm);
        await ateAPorta(entregador, p.id);
        return p;
      });
      await passo('"Recusado": o pedido é cancelado', () async {
        await marcar(entregador, pedido.id, CourierMarkKind.refused);
        expect((await cliente.orders.order(pedido.id)).status, OrderStatus.cancelled);
      });
    });

    fluxo('chat da entrega (o ADM só lê)', () async {
      final cliente = Aparelho();
      final adm = Aparelho();
      final entregador = Aparelho();
      await passo('entrar (Ana, ADM e entregador)', () async {
        await cliente.entrar('ana');
        await adm.entrar('admin');
        await entregador.entrar('entregador');
      });
      final pedido = await passo('pedido saiu para entrega', () async {
        final p = await prontoParaEntregar(cliente, adm);
        await entregador.courier.take(p.id);
        await entregador.courier.startTrip();
        return p;
      });
      await passo('o cliente manda mensagem', () => cliente.chat.send(pedido.id, body: 'Portão azul', clientMessageId: uuid()));
      await passo('o entregador lê e responde', () async {
        final t = await entregador.chat.thread(pedido.id, asCourier: true);
        expect(t.messages.map((m) => m.body), contains('Portão azul'));
        await entregador.chat.send(pedido.id, body: 'Chegando', clientMessageId: uuid(), asCourier: true);
      });
      await passo('o cliente vê a resposta', () async {
        expect((await cliente.chat.thread(pedido.id)).messages.map((m) => m.body), contains('Chegando'));
      });
      await passo('o ADM lê a conversa', () async {
        expect((await adm.chat.adminThread(pedido.id)).messages, hasLength(2));
      });
    });
  });
}
