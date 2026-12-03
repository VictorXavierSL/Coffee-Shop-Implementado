import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Opção de açúcar ou leite (023 data-model, `customization_options`).
class OptionRow {
  const OptionRow({
    required this.id,
    required this.label,
    required this.summary,
    required this.cents,
    required this.isDefault,
    required this.isAvailable,
  });

  final String id;
  final String label;
  final String summary;
  final int cents;
  final bool isDefault;
  final bool isAvailable;
}

/// Adicional já com o preço e o limite do café (`extras` + `product_extras`).
class ExtraRow {
  const ExtraRow({
    required this.id,
    required this.name,
    required this.one,
    required this.many,
    required this.cents,
    required this.max,
    required this.isAvailable,
  });

  final String id;
  final String name;
  final String one;
  final String many;
  final int cents;
  final int max;
  final bool isAvailable;

  String short(int quantity) => quantity == 1 ? one : many.replaceAll('{n}', '$quantity');
}

/// O que um café aceita: açúcar sempre, leite só nos cafés com leite, e os adicionais dele.
class ProductOptions {
  const ProductOptions({required this.sugar, required this.milk, required this.extras});

  final List<OptionRow> sugar;

  /// `null` = café sem leite.
  final List<OptionRow>? milk;
  final List<ExtraRow> extras;

  OptionRow get sugarDefault => sugar.firstWhere((o) => o.isDefault, orElse: () => sugar.first);
  OptionRow? get milkDefault => milk?.firstWhere((o) => o.isDefault, orElse: () => milk!.first);

  OptionRow? sugarById(String id) => _find(sugar, id);
  OptionRow? milkById(String id) => milk == null ? null : _find(milk!, id);
  ExtraRow? extraById(String id) {
    for (final e in extras) {
      if (e.id == id) return e;
    }
    return null;
  }

  static OptionRow? _find(List<OptionRow> list, String id) {
    for (final o in list) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// `CustomizationOptions` do contrato (só as opções disponíveis aparecem).
  Map<String, Object?> toJson() {
    Map<String, Object?> group(List<OptionRow> list, OptionRow def) => {
          'options': [
            for (final o in list)
              if (o.isAvailable) {'id': o.id, 'label': o.label, 'price': o.cents / 100},
          ],
          'defaultId': def.id,
        };
    return {
      'sugar': group(sugar, sugarDefault),
      'milk': milk == null ? null : group(milk!, milkDefault!),
      'extras': [
        for (final e in extras)
          {'id': e.id, 'name': e.name, 'price': e.cents / 100, 'maxQuantity': e.max, 'isAvailable': e.isAvailable},
      ],
      'noteMaxLength': Customization.noteMaxLength,
    };
  }
}

/// Personalização na forma canônica (research R3).
class CanonicalCustomization {
  const CanonicalCustomization({required this.sugar, required this.milk, required this.extras, required this.note});

  final String sugar;
  final String? milk;

  /// Ordenados por id, sem quantidade 0.
  final List<({String id, int quantity})> extras;
  final String? note;

  Map<String, Object?> toJson() => {
        'sugar': sugar,
        'milk': milk,
        'extras': [
          for (final e in extras) {'id': e.id, 'quantity': e.quantity},
        ],
        'note': note,
      };

  /// Parte da personalização no `merge_key`.
  String get hash => sha256.convert(utf8.encode(jsonEncode(toJson()))).toString();

  static CanonicalCustomization fromJson(Map json) => CanonicalCustomization(
        sugar: json['sugar'] as String,
        milk: json['milk'] as String?,
        extras: [
          for (final e in (json['extras'] as List? ?? const []).cast<Map>())
            (id: e['id'] as String, quantity: e['quantity'] as int),
        ],
        note: json['note'] as String?,
      );
}

/// Regras puras da personalização (023): validação, forma canônica, preço e resumo.
abstract final class Customization {
  static const noteMaxLength = 100;
  static const maxExtraItems = 10;
  static final _id = RegExp(r'^[a-z0-9_]{1,40}$');
  static final _control = RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]');
  static final _spaces = RegExp(r'\s+');

  /// Controles fora, quebras e tabulações viram espaço, espaços juntados, aparado; vazio → `null`.
  static String? cleanNote(String? raw) {
    if (raw == null) return null;
    final clean = raw.replaceAll(_control, '').replaceAll(_spaces, ' ').trim();
    return clean.isEmpty ? null : clean;
  }

  /// Formato do corpo (400). Devolve os problemas `{field, rule}`.
  static List<Map<String, String>> shape(Object? raw) {
    Map<String, String> f(String field, String rule) => {'field': field, 'rule': rule};
    if (raw == null) return const [];
    if (raw is! Map) return [f('customization', 'type')];
    final problems = <Map<String, String>>[];
    for (final key in raw.keys) {
      if (!const {'sugar', 'milk', 'extras', 'note'}.contains(key)) problems.add(f('customization.$key', 'unknown'));
    }
    if (raw['sugar'] != null && raw['sugar'] is! String) problems.add(f('customization.sugar', 'type'));
    if (raw['milk'] != null && raw['milk'] is! String) problems.add(f('customization.milk', 'type'));
    if (raw['note'] != null && raw['note'] is! String) problems.add(f('customization.note', 'type'));
    final extras = raw['extras'];
    if (extras != null) {
      if (extras is! List) {
        problems.add(f('customization.extras', 'type'));
      } else if (extras.length > maxExtraItems) {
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

  /// Confere contra as opções do café (422 `invalid_customization`) e devolve a forma canônica.
  /// `raw` já passou por [shape].
  static ({CanonicalCustomization? value, List<Map<String, String>> problems}) validate(
      Map? raw, ProductOptions options) {
    Map<String, String> f(String field, String rule) => {'field': field, 'rule': rule};
    final problems = <Map<String, String>>[];
    raw ??= const {};

    var sugar = options.sugarDefault.id;
    final sugarId = raw['sugar'] as String?;
    if (sugarId != null) {
      final o = _id.hasMatch(sugarId) ? options.sugarById(sugarId) : null;
      if (o == null) {
        problems.add(f('sugar', 'not_offered'));
      } else if (!o.isAvailable) {
        problems.add(f('sugar', 'unavailable'));
      } else {
        sugar = o.id;
      }
    }

    String? milk = options.milkDefault?.id;
    final milkId = raw['milk'] as String?;
    if (milkId != null) {
      if (options.milk == null) {
        problems.add(f('milk', 'not_allowed'));
      } else {
        final o = _id.hasMatch(milkId) ? options.milkById(milkId) : null;
        if (o == null) {
          problems.add(f('milk', 'not_offered'));
        } else if (!o.isAvailable) {
          problems.add(f('milk', 'unavailable'));
        } else {
          milk = o.id;
        }
      }
    }

    final extras = <({String id, int quantity})>[];
    final list = (raw['extras'] as List? ?? const []).cast<Map>();
    for (var i = 0; i < list.length; i++) {
      final id = list[i]['id'] as String;
      final quantity = list[i]['quantity'] as int;
      final e = _id.hasMatch(id) ? options.extraById(id) : null;
      if (e == null) {
        problems.add(f('extras[$i].id', 'not_offered'));
      } else if (quantity == 0) {
        continue;
      } else if (!e.isAvailable) {
        problems.add(f('extras[$i].id', 'unavailable'));
      } else if (quantity > e.max) {
        problems.add(f('extras[$i].quantity', 'max_quantity'));
      } else {
        extras.add((id: e.id, quantity: quantity));
      }
    }
    extras.sort((a, b) => a.id.compareTo(b.id));

    final note = cleanNote(raw['note'] as String?);
    if (note != null && note.runes.length > noteMaxLength) problems.add(f('note', 'too_long'));

    if (problems.isNotEmpty) return (value: null, problems: problems);
    return (value: CanonicalCustomization(sugar: sugar, milk: milk, extras: extras, note: note), problems: problems);
  }

  /// Leite + Σ(adicional × quantidade), em centavos (soma ao preço do tamanho; research R4).
  static int extraCents(CanonicalCustomization c, ProductOptions options) {
    var cents = c.milk == null ? 0 : (options.milkById(c.milk!)?.cents ?? 0);
    for (final e in c.extras) {
      cents += (options.extraById(e.id)?.cents ?? 0) * e.quantity;
    }
    return cents;
  }

  /// "Aveia · Pouco açúcar · +2 doses · Obs.: bem quente"; tudo padrão → `null`.
  static String? summary(CanonicalCustomization c, ProductOptions options) {
    final parts = <String>[
      if (c.milk != null && c.milk != options.milkDefault?.id) options.milkById(c.milk!)?.summary ?? c.milk!,
      if (c.sugar != options.sugarDefault.id) options.sugarById(c.sugar)?.summary ?? c.sugar,
      for (final e in c.extras) options.extraById(e.id)?.short(e.quantity) ?? e.id,
      if (c.note != null) 'Obs.: ${c.note}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// Tira da personalização o que ficou indisponível (research R6). Devolve a nova forma e as
  /// mensagens do que saiu.
  static ({CanonicalCustomization value, List<String> removed}) dropUnavailable(
      CanonicalCustomization c, ProductOptions options, String productName) {
    final removed = <String>[];
    var milk = c.milk;
    if (options.milk == null) {
      milk = null;
    } else if (milk != null) {
      final o = options.milkById(milk);
      if (o == null || !o.isAvailable) {
        final def = options.milkDefault!;
        removed.add('O leite ${o?.label ?? milk} acabou e seu $productName voltou para ${def.label}.');
        milk = def.id;
      }
    }
    var sugar = c.sugar;
    final s = options.sugarById(sugar);
    if (s == null || !s.isAvailable) sugar = options.sugarDefault.id;
    final extras = <({String id, int quantity})>[];
    for (final e in c.extras) {
      final row = options.extraById(e.id);
      if (row == null || !row.isAvailable) {
        removed.add('O adicional ${row?.name ?? e.id} acabou e saiu do seu $productName.');
      } else {
        extras.add((id: e.id, quantity: e.quantity > row.max ? row.max : e.quantity));
      }
    }
    return (value: CanonicalCustomization(sugar: sugar, milk: milk, extras: extras, note: c.note), removed: removed);
  }
}
