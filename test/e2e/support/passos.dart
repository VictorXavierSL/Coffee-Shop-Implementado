import 'package:flutter_test/flutter_test.dart';

import 'servidor.dart';

/// 009 T007: um passo nomeado de um fluxo de ponta a ponta.
///
/// Imprime `PASSO: <nome>` antes de rodar; o relatório da esteira (tool/esteira/report.dart) lê a
/// última linha dessas de cada teste e, se o teste falhar, diz "Fluxo X, passo Y" (US1 cenário 2).
Future<T> passo<T>(String nome, Future<T> Function() corpo) async {
  // ignore: avoid_print
  print('PASSO: $nome');
  return corpo();
}

/// Um fluxo de ponta a ponta: um `test` comum (sem abrir tela, G-1), com o servidor restaurado
/// antes. Sem servidor (fora da esteira), o fluxo é pulado.
///
/// Usa `test` e não `testWidgets`: o `testWidgets` troca o `HttpClient` por um falso (research R2).
void fluxo(String nome, Future<void> Function() corpo, {Timeout? timeout}) {
  test(
    nome,
    () async {
      await Servidor.resetar();
      await corpo();
    },
    skip: Servidor.disponivel ? false : 'Sem servidor: rode pela esteira (./tool/esteira.ps1 -Etapa e2e).',
    timeout: timeout ?? const Timeout(Duration(minutes: 2)),
  );
}
