// Relatório da esteira de testes (009 T004, research R7).
//
// Uso (na raiz): `dart run tool/esteira/report.dart build/esteira`
//
// Lê `etapas.txt` (uma linha por etapa: `nome|código de saída|segundos|arquivo de eventos`),
// os eventos JSON de cada etapa (`dart test -r json` e `flutter test --machine` usam o mesmo
// formato) e escreve `relatorio.json` e `relatorio.md`. Nos fluxos de ponta a ponta, o passo em
// andamento vem das linhas `PASSO: <nome>` que o teste imprime (test/e2e/support/passos.dart).
//
// Só usa `dart:` (sem pacote), para rodar em qualquer máquina com o Dart.
import 'dart:convert';
import 'dart:io';

/// Um teste que falhou, com o passo em que estava (quando o teste marca passos).
class Falha {
  Falha({required this.teste, required this.mensagem, this.passo, this.grupo});

  final String teste;
  final String mensagem;
  final String? passo;
  final String? grupo;

  Map<String, Object?> toJson() => {'teste': teste, 'grupo': grupo, 'passo': passo, 'mensagem': mensagem};
}

/// Resultado de uma etapa da esteira.
class Etapa {
  Etapa({
    required this.nome,
    required this.codigo,
    required this.segundos,
    this.total = 0,
    this.passaram = 0,
    this.pulados = 0,
    List<Falha>? falhas,
  }) : falhas = falhas ?? [];

  final String nome;
  final int codigo;
  final double segundos;
  int total;
  int passaram;
  int pulados;
  final List<Falha> falhas;

  bool get passou => codigo == 0 && falhas.isEmpty;

  Map<String, Object?> toJson() => {
        'nome': nome,
        'passou': passou,
        'codigoDeSaida': codigo,
        'segundos': segundos,
        'total': total,
        'passaram': passaram,
        'pulados': pulados,
        'falhas': [for (final f in falhas) f.toJson()],
      };
}

final _passo = RegExp(r'^PASSO: (.+)$');

/// Lê os eventos JSON de uma etapa (uma linha por evento; linhas que não são JSON são ignoradas).
void lerEventos(Etapa etapa, Iterable<String> linhas) {
  final nomes = <int, String>{};
  final grupos = <int, String>{}; // id do grupo → nome
  final grupoDoTeste = <int, String>{};
  final passoAtual = <int, String>{};
  final mensagens = <int, StringBuffer>{};

  for (final linha in linhas) {
    final t = linha.trim();
    if (!t.startsWith('{')) continue;
    Map<String, Object?> e;
    try {
      e = (jsonDecode(t) as Map).cast<String, Object?>();
    } on FormatException {
      continue;
    }
    switch (e['type']) {
      case 'group':
        final g = (e['group'] as Map).cast<String, Object?>();
        grupos[g['id'] as int] = (g['name'] as String?) ?? '';
      case 'testStart':
        final test = (e['test'] as Map).cast<String, Object?>();
        final id = test['id'] as int;
        nomes[id] = (test['name'] as String?) ?? '';
        final ids = (test['groupIDs'] as List?)?.cast<int>() ?? const [];
        final nomesDosGrupos = [for (final g in ids) grupos[g] ?? ''].where((n) => n.isNotEmpty);
        if (nomesDosGrupos.isNotEmpty) grupoDoTeste[id] = nomesDosGrupos.last;
      case 'print':
        final id = e['testID'] as int?;
        final msg = (e['message'] as String?) ?? '';
        final m = _passo.firstMatch(msg.trim());
        if (id != null && m != null) passoAtual[id] = m.group(1)!;
      case 'error':
        final id = e['testID'] as int?;
        if (id == null) break;
        (mensagens[id] ??= StringBuffer()).writeln((e['error'] as String?) ?? '');
      case 'testDone':
        final id = e['testID'] as int;
        if (e['hidden'] == true) {
          // Carregamento do arquivo: só conta se falhou (erro de compilação, por exemplo).
          if (e['result'] != 'success') {
            etapa.falhas.add(Falha(
              teste: nomes[id] ?? 'carregamento',
              mensagem: _curta(mensagens[id]?.toString() ?? 'falha ao carregar'),
            ));
          }
          break;
        }
        etapa.total++;
        if (e['skipped'] == true) {
          etapa.pulados++;
        } else if (e['result'] == 'success') {
          etapa.passaram++;
        } else {
          etapa.falhas.add(Falha(
            teste: nomes[id] ?? '#$id',
            grupo: grupoDoTeste[id],
            passo: passoAtual[id],
            mensagem: _curta(mensagens[id]?.toString() ?? 'falhou'),
          ));
        }
    }
  }
}

/// Primeiras linhas da mensagem de erro, sem a pilha inteira.
String _curta(String texto) {
  final linhas = texto.split('\n').map((l) => l.trimRight()).where((l) => l.isNotEmpty).toList();
  final corte = linhas.indexWhere((l) => l.startsWith('package:') || l.startsWith('dart:') || l.contains('.dart '));
  final uteis = corte <= 0 ? linhas : linhas.sublist(0, corte);
  return uteis.take(8).join('\n');
}

/// Escreve o relatório em Markdown.
String relatorioMd(List<Etapa> etapas, {DateTime? quando}) {
  final b = StringBuffer();
  final passou = etapas.every((e) => e.passou);
  final total = etapas.fold<double>(0, (s, e) => s + e.segundos);
  b
    ..writeln('# Esteira de testes — ${passou ? '✅ passou' : '❌ falhou'}')
    ..writeln()
    ..writeln('${(quando ?? DateTime.now()).toLocal().toString().substring(0, 16)} · '
        'tempo total ${_tempo(total)}')
    ..writeln()
    ..writeln('| Etapa | Resultado | Testes | Pulados | Tempo |')
    ..writeln('|---|---|---|---|---|');
  for (final e in etapas) {
    final testes = e.total == 0 ? '—' : '${e.passaram}/${e.total - e.pulados}';
    b.writeln('| ${e.nome} | ${e.passou ? '✅' : '❌'} | $testes | ${e.pulados == 0 ? '—' : e.pulados} | ${_tempo(e.segundos)} |');
  }
  final comFalha = etapas.where((e) => !e.passou).toList();
  if (comFalha.isNotEmpty) {
    b
      ..writeln()
      ..writeln('## Falhas');
    for (final e in comFalha) {
      b
        ..writeln()
        ..writeln('### ${e.nome}');
      if (e.falhas.isEmpty) {
        b.writeln('- A etapa saiu com o código ${e.codigo}. Veja `${e.nome}.err.log` (e `${e.nome}.log` ou `.json`).');
      }
      for (final f in e.falhas) {
        final onde = f.passo == null
            ? '**${f.teste}**'
            : 'Fluxo **${f.grupo ?? f.teste}**, passo **${f.passo}** (${f.teste})';
        b
          ..writeln('- $onde')
          ..writeln()
          ..writeln('  ```')
          ..writeln(f.mensagem.split('\n').map((l) => '  $l').join('\n'))
          ..writeln('  ```');
      }
    }
  }
  return b.toString();
}

String _tempo(double s) => s >= 60 ? '${s ~/ 60} min ${(s % 60).round()} s' : '${s.toStringAsFixed(1)} s';

/// Monta as etapas a partir da pasta da esteira.
List<Etapa> lerPasta(Directory pasta) {
  final lista = File('${pasta.path}/etapas.txt');
  if (!lista.existsSync()) throw StateError('${lista.path} não existe: a esteira não registrou etapas.');
  final etapas = <Etapa>[];
  for (final linha in lista.readAsLinesSync()) {
    final partes = linha.split('|');
    if (partes.length < 3) continue;
    final etapa = Etapa(
      nome: partes[0].trim(),
      codigo: int.tryParse(partes[1].trim()) ?? 1,
      segundos: double.tryParse(partes[2].trim().replaceAll(',', '.')) ?? 0,
    );
    final arquivo = partes.length > 3 ? partes[3].trim() : '';
    if (arquivo.isNotEmpty) {
      final f = File('${pasta.path}/$arquivo');
      if (f.existsSync()) lerEventos(etapa, f.readAsLinesSync());
    }
    etapas.add(etapa);
  }
  return etapas;
}

void main(List<String> args) {
  final pasta = Directory(args.isEmpty ? 'build/esteira' : args.first);
  final etapas = lerPasta(pasta);
  final quando = DateTime.now();
  final json = {
    'quando': quando.toUtc().toIso8601String(),
    'passou': etapas.every((e) => e.passou),
    'segundos': etapas.fold<double>(0, (s, e) => s + e.segundos),
    'etapas': [for (final e in etapas) e.toJson()],
  };
  File('${pasta.path}/relatorio.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(json));
  final md = relatorioMd(etapas, quando: quando);
  File('${pasta.path}/relatorio.md').writeAsStringSync(md);
  stdout.writeln(md);
  exitCode = etapas.every((e) => e.passou) ? 0 : 1;
}
