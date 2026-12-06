import 'dart:io';

import 'package:yaml/yaml.dart';

/// Uma operação do contrato (método + caminho), com as respostas já com `$ref` resolvido.
class ContractOperation {
  ContractOperation({
    required this.method,
    required this.pathTemplate,
    required this.responses,
    required this.parameters,
    required this.raw,
    this.requestBody,
  });

  /// Em minúsculas, como no OpenAPI (`get`, `post`...).
  final String method;

  /// Caminho do contrato, sem o prefixo do servidor (ex.: `/orders/{id}`).
  final String pathTemplate;

  /// Código HTTP (como texto, ex.: `'200'`) → objeto de resposta resolvido.
  final Map<String, Map<String, Object?>> responses;

  final List<Map<String, Object?>> parameters;
  final Map<String, Object?> raw;

  /// `requestBody` já com `$ref` resolvido (009 T008), ou `null`.
  final Map<String, Object?>? requestBody;

  /// Schema JSON do corpo da requisição, ou `null` (sem corpo ou corpo binário).
  Map<String, Object?>? get requestSchema {
    final content = requestBody?['content'] as Map<String, Object?>?;
    final json = content?['application/json'] as Map<String, Object?>?;
    return json?['schema'] as Map<String, Object?>?;
  }

  /// Exemplo do corpo da requisição no contrato, se houver.
  Map<String, Object?>? get requestExample {
    final content = requestBody?['content'] as Map<String, Object?>?;
    final json = content?['application/json'] as Map<String, Object?>?;
    final e = json?['example'];
    return e is Map<String, Object?> ? e : null;
  }

  /// `security: []` no contrato: a rota não pede token (009 T009).
  bool get isPublic => raw['security'] is List && (raw['security'] as List).isEmpty;

  /// Tags da operação (`ADM`, `Entregador`, `Demonstração`, `Chat`...).
  List<String> get tags => [for (final t in (raw['tags'] as List<Object?>?) ?? const []) '$t'];

  bool get isSimulated => raw['x-simulated'] == true;

  /// Rótulo usado nas mensagens de divergência: `POST /orders/quote`.
  String get label => '${method.toUpperCase()} $pathTemplate';

  /// Schema JSON da resposta com esse status, ou `null` quando ela não tem corpo.
  Map<String, Object?>? responseSchema(int status) {
    final response = responses['$status'] ?? responses['default'];
    final content = response?['content'] as Map<String, Object?>?;
    final json = content?['application/json'] as Map<String, Object?>?;
    return json?['schema'] as Map<String, Object?>?;
  }

  bool expectsStatus(int status) =>
      responses.containsKey('$status') || responses.containsKey('default');
}

/// O `openapi.yaml` carregado, com `$ref` resolvido e busca de rota por método e caminho.
class ContractDocument {
  ContractDocument._(this._root) {
    final paths = (_root['paths'] as Map<String, Object?>?) ?? const {};
    for (final entry in paths.entries) {
      final item = entry.value as Map<String, Object?>;
      for (final method in const ['get', 'post', 'put', 'patch', 'delete']) {
        final op = item[method] as Map<String, Object?>?;
        if (op == null) continue;
        final responses = <String, Map<String, Object?>>{};
        final rawResponses = (op['responses'] as Map<String, Object?>?) ?? const {};
        for (final r in rawResponses.entries) {
          responses[r.key] = _resolve(r.value) as Map<String, Object?>;
        }
        final parameters = [
          for (final p in (op['parameters'] as List<Object?>?) ?? const [])
            _resolve(p) as Map<String, Object?>,
        ];
        _operations.add(ContractOperation(
          method: method,
          pathTemplate: entry.key,
          responses: responses,
          parameters: parameters,
          raw: op,
          requestBody: _resolve(op['requestBody']) as Map<String, Object?>?,
        ));
      }
    }
  }

  /// Lê o contrato a partir do texto YAML.
  factory ContractDocument.fromYaml(String text) =>
      ContractDocument._(_plain(loadYaml(text)) as Map<String, Object?>);

  /// Lê o contrato de um arquivo.
  factory ContractDocument.loadFile(String path) =>
      ContractDocument.fromYaml(File(path).readAsStringSync());

  /// Procura `packages/api_contract/openapi.yaml` subindo a partir da pasta atual
  /// (funciona rodando os testes no `core`, no `server` ou no próprio pacote).
  factory ContractDocument.locate() {
    var dir = Directory.current.absolute;
    while (true) {
      for (final candidate in [
        '${dir.path}/packages/api_contract/openapi.yaml',
        '${dir.path}/api_contract/openapi.yaml',
        if (dir.path.replaceAll('\\', '/').endsWith('/api_contract')) '${dir.path}/openapi.yaml',
      ]) {
        if (File(candidate).existsSync()) return ContractDocument.loadFile(candidate);
      }
      final parent = dir.parent;
      if (parent.path == dir.path) {
        throw StateError('packages/api_contract/openapi.yaml não encontrado a partir de '
            '${Directory.current.path}');
      }
      dir = parent;
    }
  }

  final Map<String, Object?> _root;
  final List<ContractOperation> _operations = [];

  /// Versão do contrato (`info.version`), ex.: `1.0.0`.
  String get version => (_root['info'] as Map<String, Object?>)['version'].toString();

  List<ContractOperation> get operations => List.unmodifiable(_operations);

  /// Schema de `components/schemas/<name>`, já resolvido.
  Map<String, Object?> schema(String name) =>
      _resolve({r'$ref': '#/components/schemas/$name'}) as Map<String, Object?>;

  /// Acha a operação pelo método e pelo caminho real (ex.: `GET /orders/ord_1001`).
  /// Aceita o caminho com ou sem o prefixo `/v1` e ignora a query string.
  ContractOperation? find(String method, String path) {
    var clean = path.split('?').first;
    if (clean.startsWith('/v1/')) clean = clean.substring(3);
    if (clean.length > 1 && clean.endsWith('/')) clean = clean.substring(0, clean.length - 1);
    final segments = clean.split('/').where((s) => s.isNotEmpty).toList();
    final m = method.toLowerCase();
    ContractOperation? templated;
    for (final op in _operations) {
      if (op.method != m) continue;
      final tpl = op.pathTemplate.split('/').where((s) => s.isNotEmpty).toList();
      if (tpl.length != segments.length) continue;
      var exact = true;
      var matches = true;
      for (var i = 0; i < tpl.length; i++) {
        if (tpl[i].startsWith('{') && tpl[i].endsWith('}')) {
          exact = false;
        } else if (tpl[i] != segments[i]) {
          matches = false;
          break;
        }
      }
      if (!matches) continue;
      if (exact) return op; // rota fixa ganha de rota com parâmetro (/orders/quote × /orders/{id})
      templated ??= op;
    }
    return templated;
  }

  Object? _resolve(Object? node, [int depth = 0]) {
    if (depth > 40) throw StateError(r'$ref em ciclo no contrato');
    if (node is Map<String, Object?>) {
      final ref = node[r'$ref'];
      if (ref is String) {
        final target = _pointer(ref);
        final resolved = _resolve(target, depth + 1) as Map<String, Object?>;
        if (node.length == 1) return resolved;
        // $ref com irmãos (ex.: description): junta os dois.
        return {
          ...resolved,
          for (final e in node.entries)
            if (e.key != r'$ref') e.key: _resolve(e.value, depth + 1),
        };
      }
      return {for (final e in node.entries) e.key: _resolve(e.value, depth + 1)};
    }
    if (node is List<Object?>) return [for (final v in node) _resolve(v, depth + 1)];
    return node;
  }

  Object? _pointer(String ref) {
    if (!ref.startsWith('#/')) throw StateError('Só \$ref locais são suportados: $ref');
    Object? current = _root;
    for (final part in ref.substring(2).split('/')) {
      final key = part.replaceAll('~1', '/').replaceAll('~0', '~');
      if (current is! Map<String, Object?> || !current.containsKey(key)) {
        throw StateError('\$ref inexistente no contrato: $ref');
      }
      current = current[key];
    }
    return current;
  }

  static Object? _plain(Object? node) {
    if (node is YamlMap) {
      return <String, Object?>{for (final e in node.entries) e.key.toString(): _plain(e.value)};
    }
    if (node is YamlList) return <Object?>[for (final v in node) _plain(v)];
    return node;
  }
}
