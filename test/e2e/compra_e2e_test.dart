@Tags(['e2e'])
library;

import 'package:coffee_shop/app/post_login_router.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/compra.dart';
import 'support/passos.dart';
import 'support/servidor.dart';

/// 009 T018: fluxos de compra (007, 011, 014, 015, 022, 023) de ponta a ponta.
///
/// Pagamento pelos cafés de cenário (FR-004): Caffe Mocha sempre aprova, Mocha Fusi sempre recusa,
/// Caffe Panna sempre estorna.
void main() {
  group('compra', () {
    fluxo('primeiro login sem endereço → cadastro do endereço (CEP pelo plano B)', () async {
      final a = Aparelho();
      final sessao = await passo('o Davi entra (conta sem endereço)', () => a.entrar('davi'));
      await passo('o app pede o endereço antes da Home', () async {
        expect(PostLoginRouter.stepsFor(sessao.user).first, LoginStep.address);
      });
      final cep = await passo('consultar o CEP', () => a.address.lookup('77006002'));
      await passo('salvar o endereço', () async {
        final salvo = await a.address.save(DeliveryAddress(
          cep: cep.cep,
          street: cep.street ?? 'Avenida JK',
          district: cep.district ?? 'Plano Diretor Sul',
          block: '104 Sul',
          lot: '10',
          formatted: 'Quadra 104 Sul, Lote 10, Palmas - TO',
        ));
        expect(salvo.city, 'Palmas');
      });
      await passo('agora vai direto à Home', () async {
        expect(PostLoginRouter.stepsFor(await a.auth.me()), [LoginStep.home]);
      });
    });

    fluxo('carrinho lateral → completo, com personalização', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('esvaziar o carrinho', () => esvaziar(a));
      final opcoes = await passo('ler as opções de personalização do Caffe Mocha', () async {
        final p = await a.catalog.product('p_caffe_mocha');
        expect(p.customization, isNotNull);
        return p.customization!;
      });
      final cart = await passo('adicionar personalizado pelo painel lateral', () => a.cart.add('p_caffe_mocha',
          customization: Customization(
            sugar: opcoes.sugar.options.last.id,
            milk: opcoes.milk?.options.last.id,
            extras: {if (opcoes.extras.isNotEmpty) opcoes.extras.first.id: 1},
            note: 'Sem canela',
          )));
      await passo('o carrinho completo mostra o resumo da personalização', () async {
        expect(cart.count, 1);
        expect(cart.lines.single.customizationSummary, isNotNull);
      });
      await passo('editar: tamanho G e 2 unidades', () async {
        final linha = cart.lines.single;
        final editado = await a.cart.edit(linha.lineId, size: 'L', quantity: 2, customization: linha.customization);
        expect(editado.lines.single.quantity, 2);
        expect(editado.summary.total, greaterThan(cart.summary.total));
      });
    });

    fluxo('cupom no pedido (LEVE2)', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('esvaziar e pôr um Caffe Mocha', () async {
        await esvaziar(a);
        await a.cart.add('p_caffe_mocha');
      });
      final semCupom = await passo('ver o total sem cupom', () => a.cart.get());
      final comCupom = await passo('aplicar o LEVE2', () async {
        final c = await a.coupons.apply('LEVE2');
        expect(c.summary.coupon, isNotNull);
        expect(c.summary.total, lessThan(semCupom.summary.total));
        return c;
      });
      await passo('tirar o cupom volta o total', () async {
        final c = await a.coupons.remove();
        expect(c.summary.coupon, isNull);
        // O desconto que sobra é o da taxa de entrega (R$ 7,00 cobrada como R$ 5,00), não o cupom.
        expect(c.summary.total, semCupom.summary.total);
        expect(c.summary.total, greaterThan(comCupom.summary.total));
      });
    });

    fluxo('cartão novo e pagamento aprovado', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final cartao = await passo('cadastrar um cartão de teste', () => a.cards.create(
          const CardDraft(number: '4111111111111111', holderName: 'ANA SOUZA', expiry: '12/30', cvv: '123')));
      await passo('só o mascarado volta', () async => expect(cartao.last4, '1111'));
      final pedido = await passo('pagar um Caffe Mocha no crédito', () => comprarNoCartao(a, 'p_caffe_mocha', cartao.id));
      await passo('ver o resultado: aprovado', () async {
        expect(pedido.status, OrderStatus.placed);
        expect((await a.cart.get()).count, 0, reason: 'o carrinho sai na aprovação');
      });
    });

    fluxo('pagamento recusado', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final cartao = await passo('usar o cartão salvo', () async => (await a.cards.list()).first);
      final pedido = await passo('pagar um Mocha Fusi', () => comprarNoCartao(a, 'p_mocha_fusi', cartao.id));
      await passo('ver o resultado: recusado, o carrinho fica', () async {
        expect(pedido.status, OrderStatus.notPaid);
        expect((await a.cart.get()).count, 1);
      });
    });

    fluxo('pagamento estornado', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final cartao = await passo('usar o cartão salvo', () async => (await a.cards.list()).first);
      final pedido = await passo('pagar um Caffe Panna', () => comprarNoCartao(a, 'p_caffe_panna', cartao.id));
      await passo('ver o resultado: estornado', () async {
        expect(pedido.status, OrderStatus.notPaid);
        expect(pedido.payment, isNotNull);
      });
    });

    fluxo('Pix pago', () async {
      final a = Aparelho();
      final adm = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final pedido = await passo('fazer o pedido no Pix', () => comprarNoPix(a, 'p_caffe_mocha'));
      await passo('a tela do Pix tem QR e copia e cola', () async {
        final pix = await a.orders.pix(pedido.id);
        expect(pix.status, PixStatus.awaiting);
        expect(pix.code, isNotEmpty);
        expect(pix.isDemo, isTrue);
      });
      await passo('o banco simulado confirma (atalho do ADM)', () async {
        await adm.entrar('admin');
        await adm.admin.settlePix(pedido.id);
      });
      await passo('o pedido fica confirmado', () async {
        expect((await a.orders.pix(pedido.id)).status, PixStatus.paid);
        expect((await a.orders.order(pedido.id)).status, OrderStatus.placed);
      });
    });

    fluxo('Pix expirado', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final pedido = await passo('fazer o pedido no Pix', () => comprarNoPix(a, 'p_caffe_mocha'));
      await passo('esperar o prazo da esteira (8 s) vencer', () async {
        final status = await esperar(() async => (await a.orders.pix(pedido.id)).status, (s) => s == PixStatus.expired,
            limite: const Duration(seconds: 30));
        expect(status, PixStatus.expired);
      });
      await passo('"Gerar novo Pix" dá código e prazo novos', () async {
        final novo = await a.orders.renewPix(pedido.id);
        expect(novo.status, PixStatus.awaiting);
        await a.orders.cancelPix(pedido.id);
      });
    });
  });
}
