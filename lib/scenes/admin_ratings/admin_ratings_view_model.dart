import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_ratings_coordinator.dart';
import 'admin_ratings_server.dart';

/// Filtro da moderação (026 US5).
enum RatingFilter {
  all('Café: todas'),
  blocked('Bloqueadas'),
  featured('Em destaque'),
  orders('Pedidos');

  const RatingFilter(this.label);
  final String label;
}

/// Moderação (026 US5, FR-007): café → bloquear com motivo interno (sai da média), desbloquear,
/// destacar (1 por café) e excluir; pedido → ler e excluir. Lembrete da política no topo.
class AdminRatingsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminRatingsViewModel({required AdminRatingsServer server, required AdminRatingsCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminRatingsServer _server;
  final AdminRatingsCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const policy = 'Bloqueie só avaliações ofensivas, com dados pessoais ou fora do assunto. '
      'Crítica honesta fica: ela também ajuda a loja.';
  static const emptyText = 'Nenhuma avaliação neste filtro.';

  RatingFilter _filter = RatingFilter.all;
  List<AdminRating> _items = const [];
  String? _cursor;

  RatingFilter get filter => _filter;
  List<AdminRating> get items => _items;
  bool get hasMore => _cursor != null;

  Future<AdminRatingPage> _fetch(String? cursor) => _server.page(
        kind: _filter == RatingFilter.orders ? 'order' : 'product',
        blocked: _filter == RatingFilter.blocked ? true : null,
        featured: _filter == RatingFilter.featured ? true : null,
        cursor: cursor,
      );

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminRatings, () => _fetch(null), (AdminRatingPage p) {
      _items = p.items;
      _cursor = p.nextCursor;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  Future<void> selectFilter(RatingFilter f) async {
    if (f == _filter) return;
    _filter = f;
    await load();
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null) return;
    try {
      final p = await _fetch(cursor);
      _items = [..._items, ...p.items];
      _cursor = p.nextCursor;
      notifyListeners();
    } on ApiException catch (e) {
      handleAdminError(e);
    }
  }

  Future<void> _act(String done, Future<void> Function() action) async {
    try {
      await action();
      _coordinator.showMessage(AppMessageFactory.success(done));
      await load();
    } on ApiException catch (e) {
      handleAdminError(e);
    }
  }

  Future<void> block(AdminRating r) async {
    final values = await _coordinator.editFields(
      title: 'Bloquear avaliação',
      saveLabel: 'Bloquear',
      fields: const [AdminField(key: 'reason', label: 'Motivo interno (o cliente não vê)', maxLength: 250)],
    );
    final reason = values?['reason']?.trim();
    if (reason == null) return;
    if (reason.isEmpty) {
      _coordinator.showMessage(AppMessageFactory.error('Escreva o motivo do bloqueio.'));
      return;
    }
    await _act('Avaliação bloqueada: saiu do público e da média.', () => _server.block(r.id, reason));
  }

  Future<void> unblock(AdminRating r) => _act('Avaliação desbloqueada.', () => _server.unblock(r.id));
  Future<void> feature(AdminRating r) => _act('Avaliação em destaque.', () => _server.feature(r.id));

  Future<void> delete(AdminRating r) async {
    final ok = await _coordinator.confirm(
      title: 'Excluir avaliação?',
      message: r.isProduct ? 'O cliente poderá avaliar este café de novo.' : 'A avaliação do pedido será apagada.',
      confirmLabel: 'Excluir',
    );
    if (!ok) return;
    await _act('Avaliação excluída.', () => _server.delete(r.id));
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Avaliações', onBack: _coordinator.close);

  List<SelectableChipViewModel> get filterChips => [
        for (final f in RatingFilter.values)
          SelectableChipFactory.category(label: f.label, isSelected: _filter == f, onSelected: () => selectFilter(f)),
      ];

  List<RatingModerationTileViewModel> get tiles => [
        for (final r in _items)
          RatingModerationTileFactory.make(
            title: r.isProduct ? (r.productName ?? 'Café') : 'Pedido ${AdminFormat.orderNumber(r.orderId ?? r.id)}',
            author: r.authorName,
            date: AdminFormat.dateTime(r.createdAt),
            stars: r.rating,
            comment: r.comment,
            blocked: r.blocked,
            featured: r.featured,
            blockReason: r.blockReason,
            actions: [
              if (r.isProduct && !r.blocked) RatingModerationAction(label: 'Bloquear', onTap: () => block(r), destructive: true),
              if (r.isProduct && r.blocked) RatingModerationAction(label: 'Desbloquear', onTap: () => unblock(r)),
              if (r.isProduct && !r.blocked && !r.featured) RatingModerationAction(label: 'Destacar', onTap: () => feature(r)),
              RatingModerationAction(label: 'Excluir', onTap: () => delete(r), destructive: true),
            ],
          ),
      ];

  ActionButtonViewModel get moreButton => ActionButtonFactory.outline(label: 'Ver mais', onPressed: loadMore);
}
