@Tags(['e2e'])
library;

import 'dart:convert';
import 'dart:math';

import 'package:coffee_shop/app/post_login_router.dart';
import 'package:coffee_shop/scenes/login/login_server.dart';
import 'package:coffee_shop/scenes/login/login_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../scenes/login_view_model_test.dart' show FakeLoginCoordinator;
import 'support/passos.dart';
import 'support/servidor.dart';

/// 009 T015: fluxos de conta (005, 021) de ponta a ponta, contra o servidor de teste.
void main() {
  Future<int> loginPelaTela(Aparelho a, String identificador, String senha) async {
    final coordinator = FakeLoginCoordinator();
    await (LoginViewModel(server: DefaultLoginServer(authRepository: a.auth), coordinator: coordinator)
          ..onIdentifierChanged(identificador)
          ..onPasswordChanged(senha))
        .submit();
    return coordinator.homeCalls;
  }

  Future<ApiException> falha(Future<void> Function() fn) async {
    try {
      await fn();
    } on ApiException catch (e) {
      return e;
    }
    fail('era para falhar');
  }

  group('conta', () {
    fluxo('login por e-mail', () async {
      final a = Aparelho();
      await passo('entrar pela tela com o e-mail', () async => expect(await loginPelaTela(a, 'ana@coffee.dev', senhaDemo), 1));
      await passo('a sessão é da Ana', () async => expect((await a.auth.me()).name, 'Ana Souza'));
    });

    fluxo('login por nome de usuário', () async {
      final a = Aparelho();
      await passo('entrar pela tela com o usuário', () async => expect(await loginPelaTela(a, 'ana', senhaDemo), 1));
      await passo('senha errada mostra a mensagem genérica', () async {
        final b = Aparelho();
        final e = await falha(() => b.entrar('ana', 'errada1'));
        expect(e.statusCode, 401);
      });
    });

    fluxo('Google e Apple simulados', () async {
      final a = Aparelho();
      await passo('entrar com o Google (Bia)', () async {
        final s = await a.auth.external(AuthProvider.google);
        expect(s.user.name, startsWith('Bia'));
      });
      final b = Aparelho();
      await passo('entrar com a Apple (Caio)', () async {
        final s = await b.auth.external(AuthProvider.apple);
        expect(s.user.name, startsWith('Caio'));
      });
    });

    fluxo('criar conta com o aceite dos termos', () async {
      final a = Aparelho();
      final n = Random().nextInt(1 << 20);
      final versoes = await passo('ler as versões dos termos', () => a.legal.versions());
      final r = await passo('cadastrar', () => a.auth.register(
            name: 'Joana Prado',
            username: 'joana$n',
            email: 'joana$n@coffee.dev',
            password: 'cafe1234',
            acceptedTerms: versoes,
          ));
      await passo('depois do cadastro vem o endereço', () async {
        expect(r.session.user.termsAccepted, isTrue);
        expect(PostLoginRouter.stepsFor(r.session.user), [LoginStep.address, LoginStep.home]);
      });
      await passo('a conta nova entra pelo usuário', () async {
        final b = Aparelho();
        expect(await loginPelaTela(b, 'joana$n', 'cafe1234'), 1);
      });
    });

    fluxo('bloqueio depois de 5 senhas erradas', () async {
      final a = Aparelho();
      await passo('5 senhas erradas', () async {
        for (var i = 0; i < 5; i++) {
          await falha(() => a.entrar('davi', 'errada$i'));
        }
      });
      await passo('a senha certa também é recusada, com o tempo de espera', () async {
        final e = await falha(() => a.entrar('davi', senhaDemo));
        expect((e.statusCode, e.code), (429, 'account_locked'));
      });
    });

    fluxo('boas-vindas com a conta lembrada', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('fechar e abrir o app', () async => a.abrir());
      final conta = await passo('a boas-vindas reconhece a Ana', () async {
        final c = await a.auth.remembered();
        expect(c?.name, 'Ana Souza');
        expect(c?.sessionActive, isTrue);
        return c!;
      });
      await passo('"Entrar" com um toque', () async {
        await a.auth.resume();
        expect(a.auth.hasSession, isTrue);
        expect(conta.initials, isNotEmpty);
      });
      await passo('"Sair" esquece o aparelho', () async {
        await a.auth.logout();
        a.abrir();
        expect(await a.auth.remembered(), isNull);
      });
    });

    fluxo('sessão encerrada no meio do uso volta ao login', () async {
      // A sessão vencida pelo relógio (24 h) é coberta com o relógio controlado no servidor e no
      // simulador; aqui ela acaba de verdade: a senha trocada em outro aparelho encerra as outras.
      final celular = Aparelho();
      await passo('entrar no celular', () => celular.entrar('davi'));
      final outro = Aparelho();
      await passo('trocar a senha em outro aparelho', () async {
        await outro.entrar('davi');
        await outro.profile.changePassword(currentPassword: senhaDemo, newPassword: 'novaSenha9');
      });
      await passo('o celular recebe 401 e precisa entrar de novo', () async {
        final e = await falha(() => celular.auth.me());
        expect(e.statusCode, 401);
        expect(await loginPelaTela(Aparelho(), 'davi', 'novaSenha9'), 1);
      });
    });

    fluxo('recuperação de senha pela caixa de demonstração', () async {
      final a = Aparelho();
      await passo('pedir o código', () => a.auth.forgotPassword('davi'));
      final codigo = await passo('ler o código na caixa de demonstração', () async {
        final msgs = await a.auth.demoInbox('davi@coffee.dev');
        final c = msgs.first.code;
        expect(c, isNotNull);
        return c!;
      });
      await passo('trocar a senha com o código', () => a.auth.resetPassword(identifier: 'davi', code: codigo, newPassword: 'outraSenha7'));
      await passo('entrar com a senha nova', () async => expect(await loginPelaTela(Aparelho(), 'davi', 'outraSenha7'), 1));
      await passo('o código não vale de novo', () async {
        final e = await falha(() => a.auth.resetPassword(identifier: 'davi', code: codigo, newPassword: 'outraSenha8'));
        expect(e.statusCode, 400);
      });
    });

    fluxo('aceite de versão nova dos termos', () async {
      final adm = Aparelho();
      await passo('ADM publica a Política nova', () async {
        await adm.entrar('admin');
        await adm.admin.publishLegal('privacy', 'Teste da esteira');
      });
      final a = Aparelho();
      await passo('a Ana entra e é barrada até aceitar', () async {
        await a.entrar('ana');
        final e = await falha(() => a.catalog.categories());
        expect((e.statusCode, e.code), (403, 'terms_acceptance_required'));
      });
      await passo('aceitar libera o app', () async {
        final v = await a.legal.versions();
        await a.legal.accept(v);
        expect(await a.catalog.categories(), isNotEmpty);
      });
    });

    fluxo('baixar meus dados', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final arquivo = await passo('baixar o JSON', () => a.privacy.export(password: senhaDemo));
      await passo('o arquivo é um JSON da Ana, sem a senha', () async {
        final texto = utf8.decode(arquivo.bytes);
        final json = jsonDecode(texto) as Map;
        expect(json.toString(), contains('ana@coffee.dev'));
        expect(texto.toLowerCase(), isNot(contains('password_hash')));
      });
    });

    fluxo('excluir conta', () async {
      final a = Aparelho();
      final n = Random().nextInt(1 << 20);
      await passo('criar uma conta só para excluir', () async {
        final v = await a.legal.versions();
        await a.auth.register(name: 'Para Excluir', username: 'excluir$n', email: 'excluir$n@coffee.dev', password: 'cafe1234', acceptedTerms: v);
      });
      await passo('ver a prévia do que será apagado', () async => expect(await a.privacy.preview(), isNotNull));
      await passo('excluir com a senha', () => a.privacy.delete(password: 'cafe1234'));
      await passo('a conta não entra mais', () async {
        final e = await falha(() => Aparelho().entrar('excluir$n', 'cafe1234'));
        expect(e.statusCode, 401);
      });
    });
  });
}
