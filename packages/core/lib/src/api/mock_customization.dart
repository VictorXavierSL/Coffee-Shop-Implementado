import 'dart:convert';

import '../models/models.dart';

/// Personalização da bebida no simulador (023), **só para testes**. Mesmos dados do seed e mesmas
/// regras de `server/lib/src/cart/customization.dart`.
class MockCustomization {
  MockCustomization() {
    reset();
  }

  static const noteMaxLength = 100;
  static final _id = RegExp(r'^[a-z0-9_]{1,40}$');
  static final _control = RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]');
  static final _spaces = RegExp(r'\s+');

  /// id, grupo, rótulo, rótulo no resumo, centavos, padrão.
  static const _options = <(String, String, String, String, int, bool)>[
    ('sugar_none', 'sugar', 'Sem açúcar', 'Sem açúcar', 0, false),
    ('sugar_less', 'sugar', 'Pouco', 'Pouco açúcar', 0, false),
    ('sugar_normal', 'sugar', 'Normal', 'Açúcar normal', 0, true),
    ('sugar_more', 'sugar', 'Muito', 'Muito açúcar', 0, false),
    ('sugar_sweetener', 'sugar', 'Adoçante', 'Adoçante', 0, false),
    ('milk_whole', 'milk', 'Integral', 'Leite integral', 0, true),
    ('milk_skim', 'milk', 'Desnatado', 'Desnatado', 0, false),
    ('milk_lactose_free', 'milk', 'Sem lactose', 'Sem lactose', 0, false),
    ('milk_oat', 'milk', 'Aveia', 'Aveia', 200, false),
    ('milk_almond', 'milk', 'Amêndoa', 'Amêndoa', 200, false),
  ];

  /// id, nome, resumo singular, resumo plural, centavos, limite.
  static const _extras = <(String, String, String, String, int, int)>[
    ('extra_shot', 'Dose extra de espresso', '+1 dose', '+{n} doses', 300, 2),
    ('extra_whipped', 'Chantilly', '+1 chantilly', '+{n} chantilly', 250, 1),
    ('extra_caramel', 'Calda de caramelo', '+1 caramelo', '+{n} caramelo', 200, 2),
    ('extra_chocolate', 'Calda de chocolate', '+1 chocolate', '+{n} chocolate', 200, 2),
    ('extra_cinnamon', 'Canela', '+1 canela', '+{n} canela', 50, 1),
  ];

  static const withMilk = {'p_caffe_mocha', 'p_flat_white', 'p_caramel_machiato', 'p_iced_latte', 'p_mocha_fusi'};

  /// Produtos que aceitam leite; começa pelo seed e o ADM muda pelo cardápio (025 FR-002).
  final milkProducts = <String>{...withMilk};
  static const extrasLeftOut = {
    'p_americano': {'extra_whipped', 'extra_caramel', 'extra_chocolate'},
    'p_caffe_panna': {'extra_whipped'},
  };

  /// Opções e adicionais que "acabaram" (a regra 9 do contrato muda isto nos testes).
  final Set<String> unavailable = {};

  void reset() => unavailable.clear();

  bool _on(String id) => !unavailable.contains(id);

  List<(String, String, String, String, int, bool)> _group(String group) =>
      [for (final o in _options) if (o.$2 == group) o];

  String _default(String group) => _group(group).firstWhere((o) => o.$6).$1;

  (String, String, String, String, int, bool)? _option(String group, String id) =>
      _group(group).where((o) => o.$1 == id).firstOrNull;

  List<(String, String, String, String, int, int)> _extrasOf(String productId) =>
      [for (final e in _extras) if (!(extrasLeftOut[productId]?.contains(e.$1) ?? false)) e];

  (String, String, String, String, int, int)? _extra(String productId, String id) =>
      _extrasOf(productId).where((e) => e.$1 == id).firstOrNull;

  /// `CustomizationOptions` do detalhe do produto.
  Json optionsJson(String productId) {
    Json group(String g) => {
          'options': [
            for (final o in _group(g))
              if (_on(o.$1)) {'id': o.$1, 'label': o.$3, 'price': o.$5 / 100},
          ],
          'defaultId': _default(g),
        };
    return {
      'sugar': group('sugar'),
      'milk': milkProducts.contains(productId) ? group('milk') : null,
      'extras': [
        for (final e in _extrasOf(productId))
          {'id': e.$1, 'name': e.$2, 'price': e.$5 / 100, 'maxQuantity': e.$6, 'isAvailable': _on(e.$1)},
      ],
      'noteMaxLength': noteMaxLength,
    };
  }

  static String? cleanNote(String? raw) {
    if (raw == null) return null;
    final clean = raw.replaceAll(_control, '').replaceAll(_spaces, ' ').trim();
    return clean.isEmpty ? null : clean;
  }

  /// Formato (400).
  static List<Json> shape(Object? raw) {
    Json f(String field, String rule) => {'field': field, 'rule': rule};
    if (raw == null) return const [];
    if (raw is! Map) return [f('customization', 'type')];
    final problems = <Json>[];
    for (final key in raw.keys) {
      if (!const {'sugar', 'milk', 'extras', 'note'}.contains(key)) problems.add(f('customization.$key', 'unknown'));
    }
    for (final k in const ['sugar', 'milk', 'note']) {
      if (raw[k] != null && raw[k] is! String) problems.add(f('customization.$k', 'type'));
    }
    final extras = raw['extras'];
    if (extras != null) {
      if (extras is! List) {
        problems.add(f('customization.extras', 'type'));
      } else if (extras.length > 10) {
        problems.add(f('customization.extras', 'max_items'));
      } else {
        final seen = <Object?>{};
        for (var i = 0; i < extras.length; i++) {
          final e = extras[i];
          if (e is! Map || e['id'] is! String || e['quantity'] is! int) {
            problems.add(f('customization.extras[$i]', 'type'));
          } else if ((e['quantity'] as int) < 0 || (e['quantity'] as int) > 5) {
            problems.add(f('customization.extras[$i].quantity', 'range'));
          } else if (!seen.add(e['id'])) {
            problems.add(f('customization.extras[$i].id', 'duplicate'));
          }
        }
      }
    }
    return problems;
  }

  /// Valida contra as opções do café (422) e devolve a forma canônica.
  ({Json? value, List<Json> problems}) validate(Map? raw, String productId) {
    Json f(String field, String rule) => {'field': field, 'rule': rule};
    final problems = <Json>[];
    raw ??= const {};
    var sugar = _default('sugar');
    final sugarId = raw['sugar'] as String?;
    if (sugarId != null) {
      final o = _id.hasMatch(sugarId) ? _option('sugar', sugarId) : null;
      if (o == null) {
        problems.add(f('sugar', 'not_offered'));
      } else if (!_on(o.$1)) {
        problems.add(f('sugar', 'unavailable'));
      } else {
        sugar = o.$1;
      }
    }
    final hasMilk = milkProducts.contains(productId);
    String? milk = hasMilk ? _default('milk') : null;
    final milkId = raw['milk'] as String?;
    if (milkId != null) {
      if (!hasMilk) {
        problems.add(f('milk', 'not_allowed'));
      } else {
        final o = _id.hasMatch(milkId) ? _option('milk', milkId) : null;
        if (o == null) {
          problems.add(f('milk', 'not_offered'));
        } else if (!_on(o.$1)) {
          problems.add(f('milk', 'unavailable'));
        } else {
          milk = o.$1;
        }
      }
    }
    final extras = <Json>[];
    final list = (raw['extras'] as List? ?? const []).cast<Map>();
    for (var i = 0; i < list.length; i++) {
      final id = list[i]['id'] as String;
      final quantity = list[i]['quantity'] as int;
      final e = _id.hasMatch(id) ? _extra(productId, id) : null;
      if (e == null) {
        problems.add(f('extras[$i].id', 'not_offered'));
      } else if (quantity == 0) {
        continue;
      } else if (!_on(e.$1)) {
        problems.add(f('extras[$i].id', 'unavailable'));
      } else if (quantity > e.$6) {
        problems.add(f('extras[$i].quantity', 'max_quantity'));
      } else {
        extras.add({'id': e.$1, 'quantity': quantity});
      }
    }
    extras.sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
    final note = cleanNote(raw['note'] as String?);
    if (note != null && note.runes.length > noteMaxLength) problems.add(f('note', 'too_long'));
    if (problems.isNotEmpty) return (value: null, problems: problems);
    return (value: {'sugar': sugar, 'milk': milk, 'extras': extras, 'note': note}, problems: problems);
  }

  /// Chave de soma de linhas: produto, tamanho e a forma canônica.
  static String mergeKey(String productId, String size, Json canonical) => '$productId|$size|${jsonEncode(canonical)}';

  int extraCents(String productId, Json c) {
    var cents = c['milk'] == null ? 0 : (_option('milk', c['milk'] as String)?.$5 ?? 0);
    for (final e in (c['extras'] as List).cast<Json>()) {
      cents += (_extra(productId, e['id'] as String)?.$5 ?? 0) * (e['quantity'] as int);
    }
    return cents;
  }

  String? summary(String productId, Json c) {
    final parts = <String>[
      if (c['milk'] != null && c['milk'] != _default('milk')) _option('milk', c['milk'] as String)?.$4 ?? '',
      if (c['sugar'] != _default('sugar')) _option('sugar', c['sugar'] as String)?.$4 ?? '',
      for (final e in (c['extras'] as List).cast<Json>())
        if (_extra(productId, e['id'] as String) case final x?)
          e['quantity'] == 1 ? x.$3 : x.$4.replaceAll('{n}', '${e['quantity']}'),
      if (c['note'] != null) 'Obs.: ${c['note']}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// Tira o que ficou indisponível (research R6); devolve a nova forma e as mensagens.
  ({Json value, List<String> removed}) dropUnavailable(Json c, String productId, String productName) {
    final removed = <String>[];
    var milk = c['milk'] as String?;
    if (milk != null && !_on(milk)) {
      final def = _option('milk', _default('milk'))!;
      removed.add('O leite ${_option('milk', milk)?.$3 ?? milk} acabou e seu $productName voltou para ${def.$3}.');
      milk = def.$1;
    }
    var sugar = c['sugar'] as String;
    if (!_on(sugar)) sugar = _default('sugar');
    final extras = <Json>[];
    for (final e in (c['extras'] as List).cast<Json>()) {
      final x = _extra(productId, e['id'] as String);
      if (x == null || !_on(x.$1)) {
        removed.add('O adicional ${x?.$2 ?? e['id']} acabou e saiu do seu $productName.');
      } else {
        extras.add(e);
      }
    }
    return (value: {'sugar': sugar, 'milk': milk, 'extras': extras, 'note': c['note']}, removed: removed);
  }
}
