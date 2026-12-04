import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'order_rating_coordinator.dart';
import 'order_rating_server.dart';

/// Um item avaliável: a experiência do pedido ou um café do pedido.
class RatingEntry {
  RatingEntry.order({required this.orderId, required bool pickUp, this.review})
      : productId = null,
        name = 'Como foi o pedido?',
        detail = pickUp ? 'Atendimento e retirada' : 'Atendimento, entrega e embalagem',
        imageUrl = null;

  RatingEntry.product({required String this.productId, required this.name, required this.detail, this.imageUrl, this.review})
      : orderId = null;

  final String? orderId;
  final String? productId;
  final String name;
  final String detail;
  final String? imageUrl;
  MyReview? review;

  bool get isOrder => orderId != null;
  bool get done => review != null;
  String get key => isOrder ? 'order' : productId!;
}

/// Avaliação do pedido (019): "Como foi o pedido?" e os cafés do pedido, um por vez. Envio
/// idempotente; uma falha mantém o que o cliente escolheu e digitou (R5).
class OrderRatingViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  OrderRatingViewModel({
    required this.orderId,
    required OrderRatingServer server,
    required OrderRatingCoordinator coordinator,
  })  : _server = server,
        _coordinator = coordinator;

  final String orderId;
  final OrderRatingServer _server;
  final OrderRatingCoordinator _coordinator;

  static const thanks = 'Obrigado pela avaliação!';
  static const ratingRequired = 'Escolha de 1 a 5 estrelas.';
  static const tooLong = 'O comentário passou de 250 caracteres.';
  static const notAllowed = InterScreenTexts.reviewNotAllowed;
  static const notReceived = InterScreenTexts.orderNotReceived;

  List<RatingEntry> _entries = const [];
  RatingEntry? _editing;
  int _draftRating = 0;
  String _draftComment = '';
  String? _formError;
  bool _saving = false;
  String? _loadError;

  List<RatingEntry> get entries => _entries;
  RatingEntry? get editing => _editing;
  String? get loadError => _loadError;
  bool get isSaving => _saving;
  int get draftRating => _draftRating;
  String get draftComment => _draftComment;
  String? get formError => _formError;

  /// Tudo avaliado.
  bool get allDone => _entries.isNotEmpty && _entries.every((e) => e.done);

  Future<void> load() async {
    _loadError = null;
    final error = await runBlocking(InterScreenTexts.orderRating, _fetch, (List<RatingEntry>? list) {
      // `null`: o pedido ainda não foi recebido (o servidor não manda `rating`).
      if (list == null) _loadError = notReceived;
      _entries = list ?? const [];
      notifyListeners();
    });
    if (error != null && _entries.isEmpty) {
      _loadError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    }
  }

  Future<List<RatingEntry>?> _fetch() async {
    final order = await _server.order(orderId);
    final state = order.rating;
    if (state == null) return null;
    final seen = <String>{};
    final lines = [for (final i in order.items) if (seen.add(i.productId)) i];
    // A avaliação já feita de cada café vem do detalhe do produto (para editar, US3).
    final products = await Future.wait(lines.map((l) => _server.product(l.productId)));
    return [
      RatingEntry.order(orderId: order.id, pickUp: order.deliveryType == DeliveryType.pickUp, review: state.rating),
      for (var k = 0; k < lines.length; k++)
        RatingEntry.product(
          productId: lines[k].productId,
          name: lines[k].name,
          detail: _sizeLabel(lines[k]),
          imageUrl: lines[k].imageUrl,
          review: products[k].myReview,
        ),
    ];
  }

  static String _sizeLabel(OrderLine l) {
    final size = const {'S': 'P', 'M': 'M', 'L': 'G'}[l.size] ?? l.size;
    return l.sizeMl == null ? 'Tamanho $size' : 'Tamanho $size · ${l.sizeMl} ml';
  }

  /// "Avaliar" ou "Editar avaliação": abre o formulário com o que já foi enviado.
  void open(RatingEntry entry) {
    _editing = entry;
    _draftRating = entry.review?.rating ?? 0;
    _draftComment = entry.review?.comment ?? '';
    _formError = null;
    notifyListeners();
  }

  /// Volta à lista sem enviar.
  void closeForm() {
    _editing = null;
    _formError = null;
    notifyListeners();
  }

  void setRating(int value) {
    _draftRating = value.clamp(1, 5);
    if (_formError == ratingRequired) _formError = null;
    notifyListeners();
  }

  /// O campo para em 250 caracteres como o cliente vê (FR-003).
  void setComment(String value) {
    _draftComment = ReviewText.clip(value);
    if (_formError == tooLong) _formError = null;
    notifyListeners();
  }

  Future<void> submit() async {
    final entry = _editing;
    if (entry == null || _saving) return;
    if (_draftRating < 1) {
      _formError = ratingRequired;
      notifyListeners();
      return;
    }
    if (ReviewText.count(_draftComment) > ReviewText.max) {
      _formError = tooLong;
      notifyListeners();
      return;
    }
    _saving = true;
    _formError = null;
    notifyListeners();
    final comment = ReviewText.clean(_draftComment);
    try {
      final saved = entry.isOrder
          ? await _server.saveOrderRating(orderId, _draftRating, comment)
          : await _server.saveProductReview(entry.productId!, _draftRating, comment);
      entry.review = saved;
      _editing = null;
      _coordinator.showMessage(AppMessageFactory.success(thanks));
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _formError = switch (e.code) {
        'review_not_allowed' => notAllowed,
        'order_not_received' => notReceived,
        'validation_error' => tooLong,
        _ => ErrorCatalog.resolve(e).title,
      };
    } on Object {
      _formError = InterScreenTexts.unexpectedTitle;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  void close() => _coordinator.close();

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        _coordinator.close();
      case _:
        break;
    }
  }

  // ---------------------------------------------------------------- derivados

  String actionLabel(RatingEntry e) => e.done ? 'Editar avaliação' : 'Avaliar';

  /// "Avaliado: 4 estrelas" (ou "Oculta pela moderação").
  String? statusLabel(RatingEntry e) {
    final r = e.review;
    if (r == null) return null;
    if (r.hidden) return 'Oculta pela moderação';
    return 'Avaliado: ${r.rating} ${r.rating == 1 ? 'estrela' : 'estrelas'}';
  }

  RatingFormViewModel? get form {
    final e = _editing;
    if (e == null) return null;
    final products = _entries.where((x) => !x.isOrder).toList();
    final index = products.indexOf(e);
    return RatingFormFactory.make(
      title: e.name,
      subtitle: e.isOrder ? e.detail : 'Café ${index + 1} de ${products.length} · ${e.detail}',
      rating: _draftRating,
      comment: _draftComment,
      commentCount: ReviewText.count(_draftComment),
      maxLength: ReviewText.max,
      submitLabel: 'Enviar avaliação',
      errorText: _formError,
      isSaving: _saving,
      onRatingChanged: setRating,
      onCommentChanged: setComment,
      onSubmit: submit,
    );
  }

  TopBarViewModel get topBar => TopBarFactory.back(
        title: 'Avaliar pedido',
        onBack: _editing == null ? close : closeForm,
      );

  StateViewViewModel? get contentState =>
      _loadError == null ? null : StateViewFactory.error(message: _loadError!, onRetry: load);
}
