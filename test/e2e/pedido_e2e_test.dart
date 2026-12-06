@Tags(['e2e'])
library;

import 'dart:convert';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/compra.dart';
import 'support/passos.dart';
import 'support/servidor.dart';

/// 009 T019: fluxos do pedido e da entrega (008, 016–020) de ponta a ponta.
void main() {
  /// O ADM avança o pedido (aba Demonstração) até [alvo].
  Future<Order> avancarAte(Aparelho adm, String id, OrderStatus alvo) async {
    var o = await adm.admin.advance(id);
    for (var i = 0; i < 6 && o.status != alvo; i++) {
      o = await adm.admin.advance(id);
    }
    expect(o.status, alvo);
    return o;
  }

  group('pedido', () {
    fluxo('detalhamento pelas 5 etapas, com o mapa em cada uma', () async {
      final a = Aparelho();
      final adm = Aparelho();
      await passo('entrar (Ana e ADM)', () async {
        await a.entrar('ana');
        await adm.entrar('admin');
      });
      final pedido = await passo('pagar um pedido', () => pedidoPago(a));
      await passo('etapa 1: pedido confirmado, com mapa', () async {
        expect((await a.orders.order(pedido.id)).status, OrderStatus.placed);
        expect((await a.map.orderMap(pedido.id)).stageLabel, isNotEmpty);
      });
      for (final etapa in [OrderStatus.preparing, OrderStatus.awaitingCourier, OrderStatus.onTheWay, OrderStatus.atDoor]) {
        await passo('etapa ${etapa.apiValue}: o cliente vê a etapa e o mapa', () async {
          await adm.admin.advance(pedido.id);
          expect((await a.orders.order(pedido.id)).status, etapa);
          final mapa = await a.map.orderMap(pedido.id);
          expect(mapa.store, isNotNull);
          expect(mapa.source, MapSource.fallback, reason: 'a esteira usa o mapa simplificado (A-2)');
        });
      }
    });

    fluxo('confirmação dupla da entrega', () async {
      final a = Aparelho();
      final adm = Aparelho();
      await passo('entrar (Ana e ADM)', () async {
        await a.entrar('ana');
        await adm.entrar('admin');
      });
      final pedido = await passo('pedido pago até a porta', () async {
        final p = await pedidoPago(a);
        await avancarAte(adm, p.id, OrderStatus.atDoor);
        return p;
      });
      await passo('a animação da porta toca uma vez', () => a.orders.markDoorSeen(pedido.id));
      await passo('"Recebi meu café"', () async {
        final o = await a.orders.confirmReceived(pedido.id);
        expect(o.status, isNot(OrderStatus.completed), reason: 'falta a confirmação do entregador');
      });
      await passo('o entregador confirma: concluído', () async {
        await adm.admin.courierMark(pedido.id, 'delivered');
        expect((await a.orders.order(pedido.id)).status, OrderStatus.completed);
      });
    });

    fluxo('cancelar antes do preparo (100%) e solicitar o reembolso', () async {
      final a = Aparelho();
      final adm = Aparelho();
      await passo('entrar (Ana e ADM)', () async {
        await a.entrar('ana');
        await adm.entrar('admin');
      });
      final pedido = await passo('pagar um pedido', () => pedidoPago(a));
      await passo('a prévia devolve os produtos inteiros', () async {
        final q = await a.orders.cancellationQuote(pedido.id);
        expect(q.allowed, isTrue);
        expect(q.retainedCancellationFee, 0);
        expect(q.refundAmount, greaterThan(0));
      });
      await passo('cancelar', () async => expect((await a.orders.cancel(pedido.id)).status, OrderStatus.cancelled));
      await passo('o banco simulado confirma o cancelamento', () => adm.admin.settleCancellation(pedido.id));
      await passo('"Solicitar reembolso" (repetir com a mesma chave devolve o mesmo)', () async {
        final chave = OrderRepository.newIdempotencyKey();
        final um = await a.orders.requestRefund(pedido.id, idempotencyKey: chave);
        final dois = await a.orders.requestRefund(pedido.id, idempotencyKey: chave);
        expect(dois.id, um.id);
        expect(um.cancellation, isNotNull);
      });
    });

    fluxo('cancelar depois do preparo fica com a taxa de cancelamento', () async {
      final a = Aparelho();
      final adm = Aparelho();
      await passo('entrar (Ana e ADM)', () async {
        await a.entrar('ana');
        await adm.entrar('admin');
      });
      final pedido = await passo('pedido pago em preparação', () async {
        final p = await pedidoPago(a);
        await avancarAte(adm, p.id, OrderStatus.preparing);
        return p;
      });
      await passo('a prévia retém a taxa e a entrega', () async {
        final q = await a.orders.cancellationQuote(pedido.id);
        expect(q.allowed, isTrue);
        expect(q.retainedCancellationFee, greaterThan(0));
        expect(q.retainedDeliveryFee, greaterThan(0));
      });
      await passo('saiu para entrega: não dá mais para cancelar', () async {
        await avancarAte(adm, pedido.id, OrderStatus.onTheWay);
        expect((await a.orders.cancellationQuote(pedido.id)).allowed, isFalse);
      });
    });

    fluxo('comprovante e nota fiscal (PDF e XML)', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final pedido = await passo('pagar um pedido', () => pedidoPago(a));
      await passo('baixar o comprovante em PDF', () async {
        final f = await a.documents.receipt(pedido.id);
        expect(ascii.decode(f.bytes.take(4).toList()), '%PDF');
      });
      await passo('ver a nota emitida', () async {
        final nota = await a.documents.invoice(pedido.id);
        expect(nota.accessKey, isNotNull);
      });
      await passo('baixar o PDF e o XML da nota', () async {
        final pdf = await a.documents.invoicePdf(pedido.id);
        expect(ascii.decode(pdf.bytes.take(4).toList()), '%PDF');
        final xml = utf8.decode((await a.documents.invoiceXml(pedido.id)).bytes);
        expect(xml, startsWith('<?xml'));
      });
    });

    fluxo('avaliar o pedido e o café', () async {
      final a = Aparelho();
      final adm = Aparelho();
      await passo('entrar (Ana e ADM)', () async {
        await a.entrar('ana');
        await adm.entrar('admin');
      });
      final pedido = await passo('pedido entregue e concluído', () async {
        final p = await pedidoPago(a);
        await avancarAte(adm, p.id, OrderStatus.atDoor);
        await a.orders.confirmReceived(p.id);
        await adm.admin.courierMark(p.id, 'delivered');
        return p;
      });
      await passo('avaliar o pedido', () async {
        final r = await a.reviews.saveOrderRating(pedido.id, rating: 5, comment: 'Chegou quentinho');
        expect(r.rating, 5);
      });
      await passo('avaliar o café comprado', () async {
        final r = await a.reviews.saveProductReview('p_caffe_mocha', rating: 4, comment: 'Muito bom');
        expect(r.rating, 4);
        expect((await a.catalog.product('p_caffe_mocha')).myReview?.rating, 4);
      });
    });

    fluxo('notificações em ordem e o contador', () async {
      final a = Aparelho();
      final adm = Aparelho();
      await passo('entrar (Ana e ADM)', () async {
        await a.entrar('ana');
        await adm.entrar('admin');
        await a.notifications.markAllRead();
      });
      final pedido = await passo('pagar e avançar até sair para entrega', () async {
        final p = await pedidoPago(a);
        await avancarAte(adm, p.id, OrderStatus.onTheWay);
        return p;
      });
      await passo('a lista tem os avisos do pedido, o mais novo primeiro', () async {
        final lista = (await a.notifications.page()).items.where((n) => n.orderId == pedido.id).toList();
        expect(lista.map((n) => n.type), contains('order_confirmed'));
        final datas = lista.map((n) => n.createdAt).toList();
        expect(datas, orderedEquals([...datas]..sort((x, y) => y.compareTo(x))));
      });
      await passo('o contador conta e "ler todas" zera', () async {
        expect(await a.notifications.unreadCount(), greaterThan(0));
        await a.notifications.markAllRead();
        expect(await a.notifications.unreadCount(), 0);
      });
    });
  });
}
