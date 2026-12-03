import 'package:postgres/postgres.dart';

import '../orders/order_routes.dart' show QueryFn;
import 'customization.dart';

/// Lê do banco as opções de personalização (023): açúcar, leite, adicionais e o que cada café aceita.
abstract final class CustomizationStore {
  static Future<Map<String, ProductOptions>> load(QueryFn q, Iterable<String> productIds) async {
    final ids = productIds.toSet().toList();
    if (ids.isEmpty) return const {};
    final options = await q('''
      SELECT id, group_code, label, summary_label, (price * 100)::int, is_default, is_available
        FROM customization_options ORDER BY position''');
    final sugar = <OptionRow>[];
    final milk = <OptionRow>[];
    for (final r in options) {
      final row = OptionRow(
        id: r[0] as String,
        label: r[2] as String,
        summary: r[3] as String,
        cents: r[4] as int,
        isDefault: r[5] as bool,
        isAvailable: r[6] as bool,
      );
      (r[1] == 'sugar' ? sugar : milk).add(row);
    }
    final products = await q('SELECT id, has_milk FROM products WHERE id = ANY(@ids)', {'ids': TypedValue(Type.textArray, ids)});
    final extras = await q('''
      SELECT pe.product_id, e.id, e.name, e.short_singular, e.short_plural,
             (COALESCE(pe.price_override, e.price) * 100)::int, COALESCE(pe.max_override, e.max_quantity), e.is_available
        FROM product_extras pe JOIN extras e ON e.id = pe.extra_id
       WHERE pe.product_id = ANY(@ids)
       ORDER BY e.position''', {'ids': TypedValue(Type.textArray, ids)});
    final byProduct = <String, List<ExtraRow>>{};
    for (final r in extras) {
      byProduct.putIfAbsent(r[0] as String, () => []).add(ExtraRow(
            id: r[1] as String,
            name: r[2] as String,
            one: r[3] as String,
            many: r[4] as String,
            cents: r[5] as int,
            max: r[6] as int,
            isAvailable: r[7] as bool,
          ));
    }
    return {
      for (final p in products)
        p[0] as String: ProductOptions(
          sugar: sugar,
          milk: p[1] == true ? milk : null,
          extras: byProduct[p[0]] ?? const [],
        ),
    };
  }

  static Future<ProductOptions?> forProduct(QueryFn q, String productId) async => (await load(q, [productId]))[productId];
}
