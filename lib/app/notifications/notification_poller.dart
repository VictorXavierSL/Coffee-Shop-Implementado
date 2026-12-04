import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

/// Busca do contador de notificações (020 R4): a cada 5 s com o app em primeiro plano e a
/// sessão ativa. Quando o número sobe, busca as novas desde a última vista e as entrega em
/// [fresh] (para o aviso curto). Falha mantém o último número, sem tela de erro (FR-013);
/// `401` para a busca (a sessão acabou).
class NotificationPoller {
  NotificationPoller({
    required NotificationRepository repository,
    this.interval = const Duration(seconds: 5),
    Timer Function(Duration, void Function(Timer))? periodic,
  })  : _repository = repository,
        _periodic = periodic ?? Timer.periodic;

  final NotificationRepository _repository;
  final Duration interval;
  final Timer Function(Duration, void Function(Timer)) _periodic;

  /// Não lidas (o contador da aba "Notificações").
  final ValueNotifier<int> unread = ValueNotifier(0);

  final _fresh = StreamController<List<AppNotification>>.broadcast();

  /// Novas notificações, da mais nova para a mais antiga.
  Stream<List<AppNotification>> get fresh => _fresh.stream;

  final _interScreens = StreamController<String>.broadcast();

  /// Inter tela que o ADM mandou mostrar a todos (024, só na demonstração; nunca chega a um ADM).
  Stream<String> get interScreens => _interScreens.stream;

  Timer? _timer;
  bool _busy = false;
  bool _primed = false;
  bool _paused = false;
  String? _lastId;

  bool get isRunning => _timer != null;

  /// Começa (idempotente). A primeira volta só lembra a mais recente: o que já existia não
  /// vira aviso curto.
  void start() {
    if (_timer != null) return;
    _paused = false;
    _timer = _periodic(interval, (_) => poll());
    unawaited(poll());
  }

  int _holders = 0;

  /// Uma tela que mostra o contador (a Home) segura a busca enquanto está montada. Contado: a Home
  /// nova que substitui a antiga não é parada pelo `dispose` da antiga.
  void hold() {
    _holders++;
    start();
  }

  void release() {
    if (_holders > 0) _holders--;
    if (_holders == 0) stop();
  }

  /// "Sair" ou sessão expirada: para e zera.
  void stop() {
    _holders = 0;
    _timer?.cancel();
    _timer = null;
    _primed = false;
    _lastId = null;
    unread.value = 0;
  }

  /// App em segundo plano: não busca; na volta, busca na hora.
  void pause() => _paused = true;

  void resume() {
    if (!_paused) return;
    _paused = false;
    if (_timer != null) unawaited(poll());
  }

  /// A lista marcou como lidas: o contador acompanha sem esperar a próxima volta.
  void setUnread(int value) => unread.value = value < 0 ? 0 : value;

  /// Uma volta (os testes chamam direto).
  Future<void> poll() async {
    if (_busy || _paused) return;
    _busy = true;
    try {
      final summary = await _repository.unreadSummary();
      final count = summary.count;
      final forced = summary.demoInterScreen;
      if (forced != null && !_interScreens.isClosed) _interScreens.add(forced);
      final before = unread.value;
      unread.value = count;
      if (!_primed) {
        _lastId = (await _repository.page()).items.firstOrNull?.id;
        _primed = true;
      } else if (count > before) {
        final news = (await _repository.since(_lastId)).where((n) => !n.read).toList();
        if (news.isNotEmpty) {
          _lastId = news.first.id;
          if (!_fresh.isClosed) _fresh.add(news);
        }
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) stop();
    } on Object {
      // Falha de rede: mantém o número (FR-013).
    } finally {
      _busy = false;
    }
  }

  void dispose() {
    stop();
    _fresh.close();
    _interScreens.close();
  }
}
