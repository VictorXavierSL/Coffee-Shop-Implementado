import 'dart:math';

import 'package:api_contract/api_contract.dart';

/// 009 T008 (research R4): todo campo `string` dos corpos e das buscas do `openapi.yaml`, cada um
/// com a regra do que se espera de um texto malicioso. Campo novo sem regra reprova a esteira.
enum Regra {
  /// Formato fechado (id, e-mail, CEP, código, data, opção): o texto não é aceito (4xx).
  recusa,

  /// Texto livre: aceito só dentro do tamanho e guardado **igual**, como texto (nada de `&lt;`).
  guardaLiteral,

  /// Busca ou filtro: curinga é texto; `%` e `_` nunca trazem a lista inteira.
  buscaLiteral,

  /// Vai para arquivo (PDF, XML da nota, JSON exportado): guardado como texto e escapado no arquivo.
  neutraliza,
}

/// Um campo de texto de uma operação.
class Campo {
  Campo(this.op, this.local, this.caminho, this.schema);

  final ContractOperation op;

  /// `body` ou `query`.
  final String local;

  /// Caminho no corpo (`address.line`, `items[].productId`) ou nome do parâmetro.
  final String caminho;
  final Map<String, Object?> schema;

  String get nome => caminho.split('.').last.replaceAll('[]', '');
  String get chave => '${op.label} $local:$caminho';
  int? get maxLength => schema['maxLength'] as int?;

  Regra? get regra => _excecoes[chave] ?? _porNome[nome];

  /// Textos que este campo aceita de propósito (todos os caracteres são do formato dele); a
  /// resposta continua sem 500 e o texto fica guardado como texto, nunca vira caminho ou SQL.
  Set<String> get aceitos =>
      _respostaNeutra.contains(chave) ? maliciousTexts.toSet() : _aceitos[chave] ?? _aceitosPorNome[nome] ?? const {};
}

/// Lê os campos do contrato.
List<Campo> camposDeTexto(ContractDocument contrato) {
  final out = <Campo>[];
  void walk(ContractOperation op, Map<String, Object?> s, String prefix) {
    for (final k in const ['allOf', 'oneOf', 'anyOf']) {
      for (final sub in (s[k] as List?) ?? const []) {
        walk(op, sub as Map<String, Object?>, prefix);
      }
    }
    final type = s['type'];
    if (type == 'string') {
      out.add(Campo(op, 'body', prefix, s));
      return;
    }
    if (type == 'array' && s['items'] is Map) {
      walk(op, s['items'] as Map<String, Object?>, '$prefix[]');
      return;
    }
    final props = s['properties'] as Map<String, Object?>?;
    for (final e in (props ?? const <String, Object?>{}).entries) {
      walk(op, e.value as Map<String, Object?>, prefix.isEmpty ? e.key : '$prefix.${e.key}');
    }
  }

  for (final op in contrato.operations) {
    final s = op.requestSchema;
    if (s != null) walk(op, s, '');
    for (final p in op.parameters) {
      final schema = p['schema'] as Map<String, Object?>?;
      if (p['in'] == 'query' && schema?['type'] == 'string') out.add(Campo(op, 'query', p['name'] as String, schema!));
    }
  }
  return out;
}

const _porNome = <String, Regra>{
  // Formato fechado.
  'identifier': Regra.recusa, 'email': Regra.recusa, 'remember': Regra.recusa, 'cursor': Regra.recusa,
  'currentPassword': Regra.recusa, 'username': Regra.recusa, 'deliveryType': Regra.recusa,
  'productId': Regra.recusa, 'size': Regra.recusa, 'paymentMethod': Regra.recusa, 'savedCardId': Regra.recusa,
  'cvv': Regra.recusa, 'mark': Regra.recusa, 'decision': Regra.recusa, 'chave': Regra.recusa, 'now': Regra.recusa,
  'screen': Regra.recusa, 'termsVersion': Regra.recusa, 'privacyVersion': Regra.recusa, 'provider': Regra.recusa,
  'grant': Regra.recusa, 'rememberToken': Regra.recusa, 'code': Regra.recusa, 'cep': Regra.recusa,
  'street': Regra.recusa, 'district': Regra.recusa, 'block': Regra.recusa, 'lot': Regra.recusa,
  'sugar': Regra.recusa, 'milk': Regra.recusa, 'id': Regra.recusa, 'number': Regra.recusa,
  'holderName': Regra.recusa, 'expiry': Regra.recusa, 'word': Regra.recusa, 'courierId': Regra.recusa,
  'at': Regra.recusa, 'markId': Regra.recusa, 'kind': Regra.recusa, 'after': Regra.recusa,
  'clientMessageId': Regra.recusa, 'period': Regra.recusa, 'from': Regra.recusa, 'to': Regra.recusa,
  'filter': Regra.recusa, 'status': Regra.recusa, 'type': Regra.recusa, 'role': Regra.recusa,
  'beanId': Regra.recusa, 'couponId': Regra.recusa, 'startsAt': Regra.recusa, 'endsAt': Regra.recusa,
  'extras': Regra.recusa, 'sizes': Regra.recusa, 'categories': Regra.recusa, 'products': Regra.recusa, 'categoryId': Regra.recusa,
  // Texto livre.
  'name': Regra.guardaLiteral, 'password': Regra.guardaLiteral, 'newPassword': Regra.guardaLiteral,
  'title': Regra.guardaLiteral, 'line': Regra.guardaLiteral, 'comment': Regra.guardaLiteral,
  'changesSummary': Regra.guardaLiteral, 'complement': Regra.guardaLiteral, 'reference': Regra.guardaLiteral,
  'note': Regra.guardaLiteral, 'body': Regra.guardaLiteral, 'subtitle': Regra.guardaLiteral,
  'description': Regra.guardaLiteral, 'tag': Regra.guardaLiteral, 'rule': Regra.guardaLiteral,
  'reason': Regra.guardaLiteral,
  // Busca.
  'q': Regra.buscaLiteral, 'adminId': Regra.buscaLiteral, 'courier': Regra.buscaLiteral,
  'order': Regra.buscaLiteral,
};

/// Regras de um campo numa rota só, quando ela difere do nome.
const _excecoes = <String, Regra>{
  // Filtros da listagem: id inexistente é lista vazia (031 regra 5; contrato 1.2.0).
  'GET /products query:categoryId': Regra.buscaLiteral,
  'GET /catalog/products query:categoryId': Regra.buscaLiteral,
  'GET /admin/ratings query:productId': Regra.buscaLiteral,
  'GET /admin/chats query:username': Regra.buscaLiteral,
  'GET /demo/inbox query:to': Regra.buscaLiteral,
  // Entram na nota (XML/PDF da 018) e no comprovante.
  'POST /orders body:address.title': Regra.neutraliza,
  'POST /orders body:address.line': Regra.neutraliza,
  // Entra no JSON exportado (021-B).
  'PATCH /me body:name': Regra.neutraliza,
};

/// Endereço aceita `.`, `/` e `-`: o caminho de arquivo vira só texto.
const _aceitosPorNome = <String, Set<String>>{
  'street': {'../../etc/passwd'},
  'district': {'../../etc/passwd'},
  // `_` tem formato de id; adicional, categoria ou café inexistente é ignorado ao gravar.
  'extras': {'_'},
  'categories': {'_'},
  'products': {'_'},
};

/// O texto 3 dos maliciosos (com CR e LF).
final _quebra = maliciousTexts[2];

final _aceitos = <String, Set<String>>{
  // O código do cupom perde espaços e quebras e vira maiúsculo (022): "LINHA1LINHA2" é um código válido.
  'POST /admin/coupons body:code': {_quebra},
  'PUT /admin/coupons/{id} body:code': {_quebra},
};

/// Respostas neutras de propósito: "esqueci a senha" responde 202 para qualquer identificador, para
/// não revelar se a conta existe (005 FR-012).
const _respostaNeutra = {'POST /auth/password/forgot body:identifier'};

// ----------------------------------------------------------------- montar a requisição

final _r = Random(9);

/// UUID v4 (chave de idempotência, `markId`, `clientMessageId`).
String novaChave() {
  final b = List<int>.generate(16, (_) => _r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int i, int j) => b.sublist(i, j).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
}

/// Valor válido de exemplo pelo nome do campo (as contas e ids do seed).
Object? _exemplo(String nome, Map<String, Object?> s) {
  const porNome = <String, Object>{
    'identifier': 'ana', 'email': 'ana@coffee.dev', 'password': '123456', 'currentPassword': '123456',
    'newPassword': 'novaSenha9', 'name': 'Ana Souza', 'username': 'ana.souza', 'productId': 'p_caffe_mocha',
    'size': 'M', 'deliveryType': 'deliver', 'paymentMethod': 'credit', 'savedCardId': 'card_ana', 'cvv': '123',
    'title': 'Casa', 'line': 'Quadra 104 Norte, Palmas-TO', 'cep': '77006002', 'street': 'Avenida JK',
    'district': 'Plano Diretor Sul', 'block': '104 Sul', 'lot': '10', 'termsVersion': '1.0',
    'privacyVersion': '3.0', 'provider': 'google', 'grant': 'demo-google', 'code': 'LEVE2',
    'number': '4111111111111111', 'holderName': 'ANA SOUZA', 'expiry': '12/30', 'word': 'EXCLUIR',
    'courierId': 'u_entregador', 'beanId': 'bean_cerrado', 'couponId': 'cp_leve2', 'sugar': 'sugar_normal',
    'body': 'Oi', 'reason': 'Teste da esteira', 'note': 'Nota', 'comment': 'Bom café', 'changesSummary': 'Ajustes',
    'rememberToken': 'x', 'rating': 4, 'quantity': 1, 'lat': -10.18, 'lng': -48.33,
  };
  if (s['example'] != null) return s['example'];
  if (porNome.containsKey(nome)) return porNome[nome];
  if (s['enum'] is List && (s['enum'] as List).isNotEmpty) return (s['enum'] as List).first;
  switch (s['format']) {
    case 'date-time':
      return DateTime.now().toUtc().toIso8601String();
    case 'uuid':
      return novaChave();
    case 'email':
      return 'ana@coffee.dev';
  }
  return switch (s['type']) {
    'integer' => (s['minimum'] as num?)?.toInt() ?? 1,
    'number' => (s['minimum'] as num?) ?? 1,
    'boolean' => false,
    _ => 'abc',
  };
}

/// Corpo válido (o exemplo do contrato ou os campos obrigatórios), sem o campo testado.
Object? montar(Map<String, Object?> s, [String nome = '']) {
  for (final k in const ['allOf']) {
    if (s[k] is List) {
      final out = <String, Object?>{};
      for (final sub in s[k] as List) {
        final v = montar(sub as Map<String, Object?>, nome);
        if (v is Map<String, Object?>) out.addAll(v);
      }
      return out;
    }
  }
  if (s['oneOf'] is List) return montar((s['oneOf'] as List).first as Map<String, Object?>, nome);
  if (s['anyOf'] is List) return montar((s['anyOf'] as List).first as Map<String, Object?>, nome);
  final type = s['type'];
  if (type == 'object' || s['properties'] != null) {
    final props = (s['properties'] as Map<String, Object?>?) ?? const {};
    final req = ((s['required'] as List?) ?? const []).cast<String>();
    return {
      for (final k in req)
        if (props[k] != null) k: montar(props[k] as Map<String, Object?>, k),
    };
  }
  if (type == 'array') {
    final min = (s['minItems'] as int?) ?? 0;
    return [for (var i = 0; i < max(min, 1); i++) montar(s['items'] as Map<String, Object?>, nome)];
  }
  return _exemplo(nome, s);
}

/// Põe [valor] no [caminho] (`address.line`, `items[].productId`), criando o que faltar.
void colocar(Map<String, Object?> corpo, Map<String, Object?> schema, String caminho, Object? valor) {
  final partes = caminho.split('.');
  Object? atual = corpo;
  Map<String, Object?>? sch = schema;
  for (var i = 0; i < partes.length; i++) {
    final parte = partes[i];
    final lista = parte.endsWith('[]');
    final chave = lista ? parte.substring(0, parte.length - 2) : parte;
    final m = atual as Map<String, Object?>;
    final propSchema = (sch?['properties'] as Map<String, Object?>?)?[chave] as Map<String, Object?>?;
    final ultimo = i == partes.length - 1;
    if (lista) {
      final itemSchema = propSchema?['items'] as Map<String, Object?>?;
      if (ultimo) {
        m[chave] = [valor];
        return;
      }
      final montado = montar(itemSchema ?? const {}, chave);
      final item = montado is Map<String, Object?> ? montado : <String, Object?>{};
      m[chave] = [item];
      atual = item;
      sch = itemSchema;
    } else if (ultimo) {
      m[chave] = valor;
    } else {
      final existente = m[chave];
      final montado = montar(propSchema ?? const {}, chave);
      final filho = existente is Map<String, Object?>
          ? existente
          : montado is Map<String, Object?>
              ? montado
              : <String, Object?>{};
      m[chave] = filho;
      atual = filho;
      sch = propSchema;
    }
  }
}

/// Caminho real da operação, com os ids do seed.
String caminhoReal(String template) {
  const porPrefixo = <String, String>{
    '/admin/categories/': 'latte',
    '/admin/chats/': 'ord_1001',
    '/admin/coupons/': 'cp_leve2',
    '/admin/couriers/': 'u_entregador',
    '/admin/extras/': 'extra_milk',
    '/admin/orders/': 'ord_1001',
    '/admin/products/': 'p_americano',
    '/admin/promotions/': 'promo_bogo',
    '/admin/ratings/': 'rv_mocha_1',
    '/admin/reviews/': 'ord_1001',
    '/admin/users/': 'u_davi',
    '/courier/deliveries/': 'ord_1001',
    '/demo/orders/': 'ord_1001',
    '/demo/pix/': 'ord_1001',
    '/demo/legal/': 'privacy',
    '/legal/': 'privacy',
    '/me/cards/': 'card_ana',
    '/me/cart/items/': 'linha_1',
    '/me/notifications/': 'ntf_1',
    '/me/reviews/products/': 'p_caffe_mocha',
    '/orders/': 'ord_1001',
    '/products/': 'p_caffe_mocha',
    '/product-images/': 'p_americano',
    '/promotions/': 'promo_bogo',
  };
  return template.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) {
    final antes = template.substring(0, m.start);
    for (final e in porPrefixo.entries) {
      if (antes.startsWith(e.key) && antes.length == e.key.length) return e.value;
    }
    for (final e in porPrefixo.entries) {
      if (antes == e.key) return e.value;
    }
    return 'x';
  });
}

/// Quem chama a rota: ADM, entregador, Ana ou ninguém (públicas).
String? papel(ContractOperation op) {
  final p = op.pathTemplate;
  if (p.startsWith('/admin') || p.startsWith('/demo')) return 'admin';
  if (p.startsWith('/courier')) return 'entregador';
  if (op.isPublic) return null;
  return 'ana';
}
