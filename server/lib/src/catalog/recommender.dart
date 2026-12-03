/// Café para a indicação: id, categoria, grão, disponível e posição no cardápio.
typedef RecommenderProduct = ({String id, String categoryId, String? beanId, bool available, int position});

/// Resultado: o café indicado e, quando veio dos pedidos, o café de base e a relação.
typedef RecommenderPick = ({String productId, String? basedOn, String? relation});

/// Indicação do dia (006 research R6), função **pura** e determinística: os mesmos dados dão a
/// mesma indicação. O simulador do app tem a mesma regra (`MockRecommender`).
///
/// 1. Sem pedidos → o café disponível mais consumido da loja (empate: ordem do cardápio).
/// 2. Com pedidos: para cada café pedido (do mais recente), um café disponível da mesma categoria
///    e depois do mesmo grão que a conta ainda não pediu (desempate: mais consumido, cardápio).
/// 3. Todos os relacionados já pedidos → o relacionado mais consumido.
/// 4. Nenhum café disponível → `null` (`204`).
abstract final class Recommender {
  static RecommenderPick? pick({
    required List<RecommenderProduct> products,
    required List<String> recentOrders,
    required Set<String> everOrdered,
    required Map<String, int> sold,
  }) {
    final available = products.where((p) => p.available).toList();
    if (available.isEmpty) return null;
    int best(RecommenderProduct a, RecommenderProduct b) {
      final bySold = (sold[b.id] ?? 0).compareTo(sold[a.id] ?? 0);
      return bySold != 0 ? bySold : a.position.compareTo(b.position);
    }

    final byId = {for (final p in products) p.id: p};
    for (final onlyNew in const [true, false]) {
      for (final baseId in recentOrders) {
        final base = byId[baseId];
        if (base == null) continue;
        for (final relation in const ['category', 'bean']) {
          final candidates = available.where((p) {
            if (p.id == base.id) return false;
            if (onlyNew && everOrdered.contains(p.id)) return false;
            return relation == 'category'
                ? p.categoryId == base.categoryId
                : (base.beanId != null && p.beanId == base.beanId);
          }).toList()
            ..sort(best);
          if (candidates.isNotEmpty) {
            return (productId: candidates.first.id, basedOn: base.id, relation: relation);
          }
        }
      }
    }
    final top = [...available]..sort(best);
    return (productId: top.first.id, basedOn: null, relation: null);
  }
}
