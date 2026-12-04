import 'package:postgres/postgres.dart';

import '../coupons/coupon_service.dart';
import '../orders/order_routes.dart' show QueryFn;
import '../orders/pricing.dart';
import '../payments/pix_service.dart';
import '../map/map_service.dart';
import 'customization.dart';
import 'customization_store.dart';

/// Linha do carrinho com o preço lido do banco agora (007 data-model, "Preço do carrinho").
class CartRow {
  CartRow({
    required this.lineId,
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.size,
    required this.quantity,
    required this.unitCents,
    required this.isAvailable,
    required this.scenario,
    required this.customization,
    required this.summary,
    required this.extraCents,
  });

  final String lineId;
  final String productId;
  final String name;
  final String? imageUrl;
  final String size;
  final int quantity;
  final int unitCents;
  final bool isAvailable;

  /// Marca interna do cenário de pagamento (nunca sai pela API).
  final String? scenario;

  /// Forma canônica (023) e o resumo; `unitCents` já soma leite e adicionais (`extraCents`).
  final CanonicalCustomization customization;
  final String? summary;
  final int extraCents;

  int get totalCents => unitCents * quantity;

  PricedLine get priced =>
      PricedLine(
        productId: productId,
        name: name,
        size: size,
        quantity: quantity,
        unitCents: unitCents,
        customization: customization.toJson(),
        customizationSummary: summary,
        extraCents: extraCents,
      );

  Map<String, Object?> toJson() => {
        'lineId': lineId,
        'productId': productId,
        'name': name,
        'imageUrl': imageUrl,
        'size': size,
        'quantity': quantity,
        'unitPrice': unitCents / 100,
        'lineTotal': totalCents / 100,
        'isAvailable': isAvailable,
        'customization': customization.toJson(),
        'customizationSummary': summary,
      };
}

/// Leitura e preço do carrinho (007): sempre recalculado do banco a cada leitura.
abstract final class CartService {
  static const maxLines = 30;
  static const maxQuantity = 20;

  /// `produto|tamanho|hash da personalização canônica` (023 research R3).
  static String mergeKey(String productId, String size, CanonicalCustomization customization) =>
      '$productId|$size|${customization.hash}';

  /// Linhas com o preço de agora. Escolhas que ficaram indisponíveis já saem do cálculo (R6); a
  /// gravação e o aviso ficam com [refresh].
  static Future<List<CartRow>> rows(QueryFn q, String userId) async => (await _read(q, userId)).rows;

  static Future<({List<CartRow> rows, Map<String, List<String>> removed})> _read(QueryFn q, String userId) async {
    final r = await q('''
      SELECT cl.id, cl.product_id, p.name, p.image_url, cl.size, cl.quantity, (s.price * 100)::int,
             p.is_available, p.payment_scenario, cl.customization
        FROM cart_lines cl
        JOIN products p ON p.id = cl.product_id
        JOIN product_sizes s ON s.product_id = cl.product_id AND s.code = cl.size
       WHERE cl.user_id = @user
       ORDER BY cl.position''', {'user': userId});
    final options = await CustomizationStore.load(q, [for (final row in r) row[1] as String]);
    final removed = <String, List<String>>{};
    final rows = <CartRow>[];
    for (final row in r) {
      final productId = row[1] as String;
      final name = row[2] as String;
      final o = options[productId]!;
      final stored = row[9] as Map?;
      final canonical = stored == null || stored['sugar'] == null
          ? Customization.validate(null, o).value!
          : CanonicalCustomization.fromJson(stored);
      final clean = Customization.dropUnavailable(canonical, o, name);
      if (clean.removed.isNotEmpty || stored == null || stored['sugar'] == null) {
        removed[row[0] as String] = clean.removed;
      }
      final extra = Customization.extraCents(clean.value, o);
      rows.add(CartRow(
        lineId: row[0] as String,
        productId: productId,
        name: name,
        imageUrl: row[3] as String?,
        size: row[4] as String,
        quantity: row[5] as int,
        unitCents: (row[6] as int) + extra,
        isAvailable: row[7] as bool,
        scenario: row[8] as String?,
        customization: clean.value,
        summary: Customization.summary(clean.value, o),
        extraCents: extra,
      ));
    }
    return (rows: rows, removed: removed);
  }

  /// Grava nas linhas a personalização sem o que ficou indisponível (R6), junta as que ficaram
  /// iguais e devolve os avisos `customization_removed`.
  static Future<List<Map<String, String>>> refresh(QueryFn q, String userId) async {
    final read = await _read(q, userId);
    if (read.removed.isEmpty) return const [];
    final notices = <Map<String, String>>[];
    for (final line in read.rows) {
      final messages = read.removed[line.lineId];
      if (messages == null) continue;
      for (final m in messages) {
        notices.add({'code': 'customization_removed', 'message': m});
      }
      final key = mergeKey(line.productId, line.size, line.customization);
      final same = await q('SELECT id, quantity FROM cart_lines WHERE user_id = @user AND merge_key = @key AND id <> @id',
          {'user': userId, 'key': key, 'id': line.lineId});
      if (same.isNotEmpty) {
        final total = (same.first[1] as int) + line.quantity;
        await q('UPDATE cart_lines SET quantity = @qty WHERE id = @id',
            {'qty': total > maxQuantity ? maxQuantity : total, 'id': same.first[0]});
        await q('DELETE FROM cart_lines WHERE id = @id', {'id': line.lineId});
      } else {
        await q('UPDATE cart_lines SET customization = @c, merge_key = @key WHERE id = @id',
            {'c': TypedValue(Type.jsonb, line.customization.toJson()), 'key': key, 'id': line.lineId});
      }
    }
    return notices;
  }

  /// Taxas da entrega (cheia e cobrada), das `settings`.
  /// Taxa de entrega da conta (008 FR-010): pela distância até o endereço salvo, sem rede, para o
  /// carrinho, a cotação e o pedido darem o mesmo valor.
  static Future<({int original, int charged})> fees(QueryFn q, {String? userId}) async {
    final r = await q("SELECT key, value FROM settings WHERE key LIKE 'delivery_fee%'");
    final rule = DeliveryFeeRule.fromSettings({for (final row in r) row[0] as String: row[1] as String});
    final meters = userId == null ? null : await MapService.deliveryDistance(q, userId);
    return (original: rule.originalCents(meters), charged: rule.chargedCents(meters));
  }

  static Future<PriceSummary> summaryOf(QueryFn q, List<CartRow> rows, {required bool delivery, String? userId}) async {
    final f = await fees(q, userId: userId);
    return PriceSummary.of([for (final r in rows) r.priced],
        delivery: delivery, feeOriginalCents: f.original, feeCents: f.charged);
  }

  /// Taxa de cancelamento configurada (017, `settings`).
  static Future<num> cancellationFeePercent(QueryFn q) async {
    final r = await q("SELECT value FROM settings WHERE key = 'cancellation_fee_percent'");
    return r.isEmpty ? 10 : num.tryParse(r.first[0] as String) ?? 10;
  }

  /// O `Cart` do contrato.
  static Future<Map<String, Object?>> cartJson(
    QueryFn q,
    String userId, {
    String deliveryType = 'deliver',
    List<Map<String, String>> notices = const [],
    DateTime? now,
  }) async {
    final removed = await refresh(q, userId);
    if (removed.isNotEmpty) notices = [...notices, ...removed];
    final lines = await rows(q, userId);
    final base = await summaryOf(q, lines, delivery: deliveryType == 'deliver', userId: userId);
    // 022-A (R6): o cupom aplicado é revalidado em toda resposta; se saiu, vem o aviso.
    final coupon = await CouponService.revalidate(
        q, userId, [for (final l in lines) l.priced], base, now ?? DateTime.now().toUtc());
    if (coupon.notice != null) notices = [...notices, coupon.notice!];
    final summary = coupon.summary;
    return {
      'lines': [for (final l in lines) l.toJson()],
      'count': lines.fold<int>(0, (sum, l) => sum + l.quantity),
      'deliveryType': deliveryType,
      'summary': summary.toJson(),
      'notices': notices,
      'pendingPayment': await PixService.pendingPayment(q, userId, now ?? DateTime.now().toUtc()),
      'coupon': summary.couponJson,
      // 017 FR-010: aviso do pedido.
      'cancellationFeePercent': await cancellationFeePercent(q),
    };
  }

  /// Garante a linha em `carts` e trava o carrinho da conta até o fim da transação.
  static Future<void> lock(TxSession tx, String userId, DateTime now) async {
    await tx.execute(
      Sql.named('''
        INSERT INTO carts (user_id, updated_at) VALUES (@user, @now)
        ON CONFLICT (user_id) DO UPDATE SET updated_at = EXCLUDED.updated_at'''),
      parameters: {'user': userId, 'now': now},
    );
    await tx.execute(Sql.named('SELECT 1 FROM carts WHERE user_id = @user FOR UPDATE'), parameters: {'user': userId});
  }
}
