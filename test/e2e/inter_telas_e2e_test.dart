@Tags(['e2e'])
library;

import 'dart:io';

import 'package:coffee_shop/app/inter_screens/error_catalog.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/passos.dart';
import 'support/servidor.dart';

/// 009 T022: as inter telas (003, 004) de ponta a ponta, com falhas de verdade (research R9).
void main() {
  Future<ApiException> falha(Future<void> Function() fn) async {
    try {
      await fn();
    } on ApiException catch (e) {
      return e;
    }
    fail('era para falhar');
  }

  /// Uma porta da máquina sem ninguém escutando.
  Future<int> portaFechada() async {
    final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final p = s.port;
    await s.close();
    return p;
  }

  group('inter telas', () {
    fluxo('fora do ar → "Tentar novamente" com o servidor de pé', () async {
      final fora = Aparelho(rede: HttpApiClient('http://127.0.0.1:${await portaFechada()}/v1'));
      await passo('o servidor não responde: tela de fora do ar', () async {
        final e = await falha(() => fora.health.check());
        expect(ErrorCatalog.resolve(e).kind, InterScreenKind.serverDown);
        expect(e.isNoInternet, isFalse, reason: 'fora do ar não é sem internet');
      });
      await passo('"Tentar novamente" com o servidor de pé', () => Aparelho().health.check());
    });

    fluxo('sem internet (nome que não resolve) → tela de sem internet', () async {
      final semRede = Aparelho(rede: HttpApiClient('http://servidor-da-esteira.invalid/v1'));
      await passo('a rede do aparelho falha: tela de sem internet', () async {
        final e = await falha(() => semRede.health.check());
        expect(ErrorCatalog.resolve(e).kind, InterScreenKind.noInternet);
      });
    });

    fluxo('não encontrado e café indisponível', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('pedido que não existe → não encontrado', () async {
        final e = await falha(() => a.orders.order('ord_9999'));
        expect((e.statusCode, e.code), (404, 'order_not_found'));
        expect(ErrorCatalog.resolve(e).kind, InterScreenKind.notFound);
      });
      await passo('café indisponível no carrinho → café indisponível', () async {
        final indisponivel = (await a.catalog.products()).firstWhere((p) => !p.isAvailable);
        final e = await falha(() => a.cart.add(indisponivel.id));
        expect(e.code, 'product_unavailable');
        expect(ErrorCatalog.resolve(e).kind, InterScreenKind.unavailable);
      });
    });

    fluxo('erro inesperado forçado pelo ADM', () async {
      final adm = Aparelho();
      final a = Aparelho();
      await passo('entrar (ADM e Ana)', () async {
        await adm.entrar('admin');
        await a.entrar('ana');
      });
      await passo('forçar "erro inesperado"', () => adm.admin.forceInterScreen('unexpected_error'));
      await passo('a Ana recebe o erro inesperado', () async {
        expect((await a.notifications.unreadSummary()).demoInterScreen, 'unexpected_error');
      });
    });
  });
}
