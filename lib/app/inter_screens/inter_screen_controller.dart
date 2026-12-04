import 'dart:async';
import 'dart:math';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../safe_change_notifier.dart';
import 'error_catalog.dart';
import 'inter_screen_priority.dart';
import 'inter_screen_texts.dart';
import 'loading_gate.dart';

/// Dependências das inter telas que os testes trocam (spec 004 T007).
abstract final class InterScreenEnvironment {
  /// `GET /health` (consultado na tela sem internet). O app liga ao servidor em `AppDependencies`.
  static Future<void> Function() probe = () async {};

  /// Sorteio da variação de ±20 % das esperas.
  static Random random = Random();

  /// Evento `online` do navegador (só web).
  static Stream<void> Function() onlineEvents = () => NetworkStatus.onOnline;

  static LoadingGate gate = const LoadingGate();

  /// Envio do pedido (decisão do dono, 2026-12-02): o café fumegante aparece na hora e fica no
  /// mínimo 1,2 s, mesmo com o servidor rápido.
  static LoadingGate placeOrderGate = LoadingGate.placeOrder;

  /// Esperas entre as consultas na tela sem internet: 3 s, 6 s, 12 s e depois 15 s (research B3).
  static const pollSchedule = [
    Duration(seconds: 3),
    Duration(seconds: 6),
    Duration(seconds: 12),
    Duration(seconds: 15)
  ];

  /// Sessão expirada no meio do uso (005 US5): abre a tela de senha **por cima** e devolve `true`
  /// quando a pessoa entrou de novo (a ação é repetida e a tela de baixo recarrega). `null` ou
  /// `false` → login completo. O app liga em `lib/app/session_expired.dart`.
  static Future<bool> Function()? reauthenticate;

  /// Termos novos (021-A US2): abre a tela de aceite por cima e devolve `true` depois do aceite.
  static Future<bool> Function()? acceptTerms;

  /// Perfil em análise ou bloqueado (030): o app esquece a conta e abre a tela da situação.
  /// [retry] refaz a entrada (só existe quando as credenciais estão à mão, no login). `null` →
  /// login completo. O app liga em `lib/app/session_expired.dart`.
  static void Function(ApiException error, {Future<User> Function()? retry})? accountRefused;

  static Future<bool>? _inFlight;

  /// Uma tela por cima por vez: várias chamadas com `401` ao mesmo tempo esperam a mesma.
  static Future<bool> _once(Future<bool> Function() hook) =>
      _inFlight ??= hook().whenComplete(() => _inFlight = null);

  static void reset() {
    reauthenticate = null;
    acceptTerms = null;
    accountRefused = null;
    _inFlight = null;
    probe = () async {};
    random = Random();
    onlineEvents = () => NetworkStatus.onOnline;
    gate = const LoadingGate();
    placeOrderGate = LoadingGate.placeOrder;
  }
}

/// Loading e erros previstos das cenas (spec 004): o "onde e quando"; o visual é da 003.
///
/// - [runBlocking]: loading em tela inteira com a frase (300/600 ms, [LoadingGate]); toque
///   duplo não dispara a ação de novo.
/// - [runCompact]: loading compacto numa área; a chamada mais nova vence.
/// - Erros: resolvidos pelo [ErrorCatalog]. Telas inteiras ficam em [interScreen] (uma por
///   vez, pela prioridade da FR-008); sessão expirada chama [onInterScreenAction] com
///   `goLogin`; erros de campo e avisos voltam para a cena tratar.
/// - Respostas de uma ação substituída ou depois do `dispose` são descartadas.
/// - Sem internet: consulta `GET /health` em 3, 6, 12 e depois 15 s (±20 %), na hora no evento
///   `online` e no "Tentar novamente"; quando a rede volta, repete sozinha só as leituras.
mixin InterScreenController on ChangeNotifier, SafeChangeNotifier {
  InterScreenSpec? _current;
  String? _loadingLabel;
  final Map<String, int> _compactGeneration = {};
  final Set<String> _compactVisible = {};
  Future<void> Function()? _lastAction;
  bool _lastIsRead = true;
  bool _blockingBusy = false;
  int _blockingGeneration = 0;
  bool _networkRestored = false;
  Timer? _pollTimer;
  int _pollAttempt = 0;
  bool _probing = false;
  StreamSubscription<void>? _onlineSub;
  VoidCallback? _pendingNavigation;

  /// Inter tela de tela inteira atual (sem internet, fora do ar, não encontrado, erro).
  InterScreenSpec? get interScreen => _current;

  /// Frase do loading em tela inteira, quando ele está visível.
  String? get blockingLoadingLabel => _loadingLabel;
  bool get isBlockingLoading => _loadingLabel != null;
  bool isCompactLoading(String area) => _compactVisible.contains(area);

  /// A cena navega para as ações de destino (ir ao cardápio, ao início, ao login…).
  @protected
  void onInterScreenAction(InterScreenAction action) {}

  // ------------------------------------------------------------------ execução

  /// Roda uma espera que bloqueia a tela. Devolve `null` quando deu certo ou o erro já foi
  /// mostrado em tela inteira; senão devolve o erro para a cena (campo, aviso).
  @protected
  Future<ApiException?> runBlocking<T>(
    String label,
    Future<T> Function() fetch,
    void Function(T value) apply, {
    bool isRead = true,
    LoadingGate? gate,
  }) async {
    if (_blockingBusy) return null;
    _blockingBusy = true;
    final generation = ++_blockingGeneration;
    final action = _wrap(fetch, apply);
    try {
      await (gate ?? InterScreenEnvironment.gate).run(fetch, (visible) {
        _loadingLabel = visible ? label : null;
        notifyListeners();
      }).then((value) {
        if (generation == _blockingGeneration && !isDisposed) apply(value);
      });
      if (!isDisposed) _clearCurrent();
      return null;
    } on ApiException catch (e) {
      if (generation != _blockingGeneration || isDisposed) return null;
      return _handle(e, action, isRead: isRead);
    } finally {
      _blockingBusy = false;
      _loadingLabel = null;
      notifyListeners();
    }
  }

  /// Atualização parcial numa área (categoria, busca, resumo do pedido): loading compacto; a
  /// chamada mais nova da mesma área vence. Erros que não são de tela inteira voltam à cena.
  @protected
  Future<ApiException?> runCompact<T>(String area, Future<T> Function() fetch,
      void Function(T value) apply) async {
    final generation = (_compactGeneration[area] ?? 0) + 1;
    _compactGeneration[area] = generation;
    bool isLatest() => _compactGeneration[area] == generation;
    try {
      final value = await InterScreenEnvironment.gate.run(fetch, (visible) {
        if (!isLatest()) return;
        visible ? _compactVisible.add(area) : _compactVisible.remove(area);
        notifyListeners();
      });
      if (isLatest() && !isDisposed) apply(value);
      return null;
    } on ApiException catch (e) {
      if (!isLatest() || isDisposed) return null;
      return _handle(e, _wrap(fetch, apply), isRead: true, compact: true);
    } finally {
      if (isLatest()) {
        _compactVisible.remove(area);
        notifyListeners();
      }
    }
  }

  Future<void> Function() _wrap<T>(
          Future<T> Function() fetch, void Function(T) apply) =>
      () async {
        final value = await fetch();
        if (!isDisposed) apply(value);
      };

  ApiException? _handle(ApiException e, Future<void> Function() action,
      {required bool isRead, bool compact = false}) {
    final spec = ErrorCatalog.resolve(e);
    if (spec.kind == InterScreenKind.accountState) {
      onAccountRefused(e);
      return null;
    }
    // Atualização parcial: só sem internet, fora do ar e sessão expirada saem da área (FR-011).
    final goesFullScreen = spec.kind.fullScreen &&
        (!compact ||
            spec.kind == InterScreenKind.noInternet ||
            spec.kind == InterScreenKind.serverDown);
    if (spec.kind == InterScreenKind.sessionExpired) {
      if (_current != null && _current!.priority > spec.priority) return null;
      final hook = spec.code == 'terms_acceptance_required'
          ? InterScreenEnvironment.acceptTerms
          : InterScreenEnvironment.reauthenticate;
      if (hook == null) {
        onInterScreenAction(InterScreenAction.goLogin);
      } else {
        _resumeAfter(hook, action, isRead: isRead);
      }
      return null;
    }
    if (!goesFullScreen) return e;
    _present(spec, action, isRead: isRead);
    return null;
  }

  /// Perfil em análise ou bloqueado (030). O login sobrescreve para mandar o "Tentar de novo" com
  /// as credenciais que a pessoa acabou de digitar.
  @protected
  void onAccountRefused(ApiException error) {
    final hook = InterScreenEnvironment.accountRefused;
    if (hook == null) {
      onInterScreenAction(InterScreenAction.goLogin);
    } else {
      hook(error);
    }
  }

  /// Aba Demonstração do ADM (024 FR-013): mostra a inter tela [spec] como se o erro tivesse
  /// acontecido. "Tentar novamente" dá certo na hora e a tela volta à aba.
  @protected
  void forceInterScreen(InterScreenSpec spec) => _present(spec, () async {}, isRead: true, force: true);

  /// Tela por cima (senha ou aceite); ao voltar com `true`, repete a ação.
  void _resumeAfter(Future<bool> Function() hook, Future<void> Function() action, {required bool isRead}) {
    InterScreenEnvironment._once(hook).then((ok) async {
      if (isDisposed) return;
      if (!ok) {
        onInterScreenAction(InterScreenAction.goLogin);
        return;
      }
      try {
        await action();
      } on ApiException catch (e) {
        if (!isDisposed) _handle(e, action, isRead: isRead);
      }
    });
  }

  void _present(InterScreenSpec spec, Future<void> Function() action,
      {required bool isRead, bool force = false}) {
    final current = _current;
    // Não empilha (FR-009): o novo só entra com prioridade igual ou maior.
    if (!force && current != null && spec.priority < current.priority) return;
    _pendingNavigation = null;
    _current = spec;
    _lastAction = action;
    _lastIsRead = isRead;
    _networkRestored = false;
    if (spec.kind == InterScreenKind.noInternet) {
      _startWatchingNetwork();
    } else {
      _stopWatchingNetwork();
    }
    notifyListeners();
  }

  void _clearCurrent() {
    if (_current == null) return;
    _current = null;
    _networkRestored = false;
    _stopWatchingNetwork();
    notifyListeners();
  }

  // ----------------------------------------------------------- recuperação (003)

  /// "Tentar novamente" animado: repete a última ação. `true` → a 003 toca a recuperação e o
  /// café passa ([recovered] troca o conteúdo); `false` → animação de falha, mesma tela. Se o
  /// erro mudar, a tela nova entra pela prioridade.
  Future<bool> retry() async {
    final action = _lastAction;
    if (action == null) return false;
    try {
      await action();
      return true;
    } on ApiException catch (e) {
      final spec = ErrorCatalog.resolve(e);
      if (spec.kind != _current?.kind) {
        // O erro mudou: a condição anterior já não vale (ex.: o servidor voltou e a sessão
        // expirou) — sai a tela antiga e o novo erro segue o catálogo.
        final isRead = _lastIsRead;
        _clearCurrent();
        _handle(e, action, isRead: isRead);
      }
      return false;
    }
  }

  /// O café cobriu a tela: some a inter tela e aparece o conteúdo (ou a cena navega).
  void recovered() {
    _clearCurrent();
    final navigate = _pendingNavigation;
    _pendingNavigation = null;
    navigate?.call();
  }

  /// Navegação depois de uma ação que deu certo: na hora, ou, se a ação foi repetida numa inter
  /// tela, quando o café cobrir a tela (spec 003: a troca acontece por baixo).
  @protected
  void afterRecovery(VoidCallback navigate) {
    if (_current == null) {
      navigate();
    } else {
      _pendingNavigation = navigate;
    }
  }

  /// Ação de destino da inter tela (Voltar ao cardápio, Ir para o início, Voltar ao carrinho).
  void _goTo(InterScreenAction action) {
    _clearCurrent();
    onInterScreenAction(action);
  }

  // --------------------------------------------------------------- sem internet

  void _startWatchingNetwork() {
    _pollAttempt = 0;
    _schedulePoll();
    _onlineSub ??=
        InterScreenEnvironment.onlineEvents().listen((_) => probeNetworkNow());
  }

  void _stopWatchingNetwork() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _onlineSub?.cancel();
    _onlineSub = null;
  }

  /// Próxima espera: 3, 6, 12 e depois 15 s, com ±20 % de variação.
  @visibleForTesting
  Duration nextPollDelay(int attempt) {
    const schedule = InterScreenEnvironment.pollSchedule;
    final base = schedule[min(attempt, schedule.length - 1)];
    final factor = 0.8 + 0.4 * InterScreenEnvironment.random.nextDouble();
    return base * factor;
  }

  void _schedulePoll() {
    _pollTimer?.cancel();
    _pollTimer = Timer(nextPollDelay(_pollAttempt), () {
      _pollAttempt++;
      probeNetworkNow(restart: false);
    });
  }

  /// Consulta na hora (evento `online`, "Tentar novamente"); reinicia o intervalo.
  Future<void> probeNetworkNow({bool restart = true}) async {
    if (_probing ||
        _current?.kind != InterScreenKind.noInternet ||
        _networkRestored) {
      return;
    }
    if (restart) _pollAttempt = 0;
    _pollTimer?.cancel();
    _probing = true;
    try {
      await InterScreenEnvironment.probe();
      if (isDisposed || _current?.kind != InterScreenKind.noInternet) return;
      await _onNetworkBack();
    } on ApiException catch (e) {
      if (isDisposed || _current?.kind != InterScreenKind.noInternet) return;
      if (e.isNoInternet) {
        _schedulePoll();
      } else {
        // A rede voltou, mas o servidor não responde: troca para fora do ar.
        _present(ErrorCatalog.resolve(e), _lastAction ?? () async {},
            isRead: _lastIsRead, force: true);
      }
    } finally {
      _probing = false;
    }
  }

  Future<void> _onNetworkBack() async {
    final action = _lastAction;
    if (_lastIsRead && action != null) {
      // Só leituras repetem sozinhas (research B8); o envio do pedido espera o toque.
      try {
        await action();
      } on ApiException catch (e) {
        if (isDisposed) return;
        final spec = ErrorCatalog.resolve(e);
        if (spec.kind == InterScreenKind.noInternet) {
          _schedulePoll();
        } else if (spec.kind.fullScreen) {
          _present(spec, action, isRead: true, force: true);
        } else {
          _clearCurrent();
        }
        return;
      }
    }
    _stopWatchingNetwork();
    _networkRestored = true;
    notifyListeners();
  }

  // ---------------------------------------------------------- estado para a View

  /// Tela inteira atual, montada pelas factories da 003 com os textos do catálogo.
  StateViewViewModel? get interScreenState {
    if (_loadingLabel != null) {
      return StateViewFactory.loadingWith(_loadingLabel!);
    }
    final spec = _current;
    if (spec == null) return null;
    return switch (spec.kind) {
      InterScreenKind.noInternet => StateViewFactory.noInternet(
          title: spec.title,
          message: spec.message ?? '',
          onRetry: probeNetworkNow,
          networkRestored: _networkRestored,
          onRecovered: recovered,
        ),
      InterScreenKind.serverDown => StateViewFactory.serverDown(
          title: spec.title,
          message: spec.message ?? '',
          onAnimatedRetry: retry,
          onRecovered: recovered,
        ),
      InterScreenKind.unavailable => StateViewFactory.unavailable(
          title: spec.title,
          message: spec.message,
          actionLabel: InterScreenTexts.goMenu,
          onAnimatedAction: () async => true,
          onRecovered: () => _goTo(spec.action),
        ),
      InterScreenKind.notFound => StateViewFactory.notFound(
          title: spec.title,
          message: spec.message,
          actionLabel: spec.action == InterScreenAction.goMenu
              ? InterScreenTexts.goMenu
              : InterScreenTexts.goHome,
          onAction: () => _goTo(spec.action),
        ),
      _ => spec.action == InterScreenAction.retry
          ? StateViewFactory.error(
              title: spec.title,
              message: spec.message ?? '',
              onAnimatedRetry: retry,
              onRecovered: recovered,
            )
          : StateViewFactory.error(
              title: spec.title,
              message: spec.message ?? '',
            ).copyWith(
              action: ActionButtonFactory.primary(
                label: spec.action == InterScreenAction.goCart
                    ? InterScreenTexts.goCart
                    : InterScreenTexts.goHome,
                expand: false,
                onPressed: () => _goTo(spec.action),
              ),
            ),
    };
  }

  @override
  void dispose() {
    _stopWatchingNetwork();
    super.dispose();
  }
}
