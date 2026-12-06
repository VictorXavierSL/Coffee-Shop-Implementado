@Tags(['e2e'])
library;

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/compra.dart';
import 'support/passos.dart';
import 'support/servidor.dart';

/// 009 T020: fluxos do perfil (010, 011-B, 014-C, 022-B) de ponta a ponta.
void main() {
  group('perfil', () {
    fluxo('editar nome, usuário e e-mail', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('trocar nome e usuário', () async {
        final u = await a.profile.update(name: 'Ana Souza Teste', username: 'ana.teste');
        expect((u.name, u.username), ('Ana Souza Teste', 'ana.teste'));
      });
      await passo('trocar o e-mail (pede a senha)', () async {
        final u = await a.profile.changeEmail(email: 'ana.teste@coffee.dev', password: senhaDemo);
        expect(u.email, 'ana.teste@coffee.dev');
      });
      await passo('entrar pelo usuário novo', () async => expect((await Aparelho().entrar('ana.teste')).user.name, 'Ana Souza Teste'));
    });

    fluxo('histórico de compras de 10 em 10', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('primeira página com até 10 pedidos', () async {
        final p = await a.profile.history();
        expect(p.items, isNotEmpty);
        expect(p.items.length, lessThanOrEqualTo(10));
        if (p.nextCursor != null) {
          final p2 = await a.profile.history(cursor: p.nextCursor);
          final ids = {...p.items.map((o) => o.id)};
          expect(p2.items.where((o) => ids.contains(o.id)), isEmpty, reason: '"Ver mais" sem repetir');
        }
      });
    });

    fluxo('Meus cartões: adicionar e remover', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final cartao = await passo('adicionar um cartão', () => a.cards.create(
          const CardDraft(number: '5555555555554444', holderName: 'ANA SOUZA', expiry: '11/31', cvv: '321')));
      await passo('remover', () => a.cards.remove(cartao.id));
      await passo('a lista não tem mais o cartão', () async {
        expect((await a.cards.list()).map((c) => c.id), isNot(contains(cartao.id)));
      });
    });

    fluxo('Meus cupons: "Usar" aplica no carrinho', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('salvar o CAFE10 da promoção', () => a.coupons.save('CAFE10'));
      final cupom = await passo('ver o cupom em Meus cupons', () async {
        final carteira = await a.coupons.wallet();
        return carteira.firstWhere((c) => c.code == 'CAFE10' && c.status == CouponStatus.available);
      });
      await passo('"Usar" com R\$ 20,00 ou mais no carrinho', () async {
        await esvaziar(a);
        await a.cart.add('p_caffe_mocha', quantity: 3);
        final c = await a.coupons.apply(cupom.code);
        expect(c.summary.coupon, isNotNull);
        expect(c.summary.discount, greaterThan(0));
      });
    });

    fluxo('endereço pelo perfil', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final atual = await passo('o formulário abre preenchido', () async {
        final u = await a.auth.me();
        expect(u.deliveryAddress, isNotNull);
        return u.deliveryAddress!;
      });
      await passo('trocar o lote e salvar', () async {
        final novo = await a.address.save(DeliveryAddress(
          cep: atual.cep,
          street: atual.street,
          district: atual.district,
          block: atual.block,
          lot: '22',
          formatted: atual.formatted,
        ));
        expect(novo.lot, '22');
        expect((await a.auth.me()).deliveryAddress?.lot, '22');
      });
    });
  });
}
