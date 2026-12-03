import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'pix_payment_coordinator.dart';
import 'pix_payment_server.dart';

/// Área do loading compacto da tela do Pix (a consulta nunca usa o loading de tela inteira,
/// FR-012).
const pixArea = 'pix';

/// Relógio injetável (testes): o `Timer.periodic` e o `Timer` de uma vez.
typedef PeriodicTimer = Timer Function(Duration every, void Function(Timer) tick);
typedef OnceTimer = Timer Function(Duration after, void Function() fire);

/// Tela do Pix (015): valor, QR, código copia e cola, tempo restante e "Aguardando pagamento…".
///
/// O servidor manda em tudo: a contagem é local, mas recomeça do `secondsLeft` de cada resposta
/// (research R4). Consulta a cada [pollEvery] e ao voltar ao app; quando o Pix sai de "aguardando",
/// vai sozinha ao resultado.
class PixPaymentViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  PixPaymentViewModel({
    required this.orderId,
    required PixPaymentServer server,
    required PixPaymentCoordinator coordinator,
    PeriodicTimer? periodic,
    OnceTimer? once,
    this.pollEvery = 2,
    this.copiedFor = const Duration(seconds: 2),
  })  : _server = server,
        _coordinator = coordinator,
        _periodic = periodic ?? Timer.periodic,
        _once = once ?? Timer.new;

  final String orderId;
  final PixPaymentServer _server;
  final PixPaymentCoordinator _coordinator;
  final PeriodicTimer _periodic;
  final OnceTimer _once;

  /// Consulta a cada [pollEvery] segundos do relógio (SC-003: resultado em até 3 s).
  final int pollEvery;
  final Duration copiedFor;

  PixCharge? _charge;
  int _secondsLeft = 0;
  int _ticks = 0;
  Timer? _clock;
  Timer? _copiedTimer;
  bool _copied = false;
  bool _copyFailed = false;
  bool _finishing = false;
  bool _busy = false;
  bool _demoAvailable = true;
  String? _error;

  PixCharge? get charge => _charge;
  bool get isLoaded => _charge != null;
  int get secondsLeft => _secondsLeft;
  bool get copied => _copied;

  /// A cópia falhou: o código vira texto selecionável ("toque e segure").
  bool get copyFailed => _copyFailed;
  bool get isBusy => _busy;
  String? get error => _error;
  bool get isAwaiting => _charge?.status == PixStatus.awaiting;

  /// "09:59".
  String get timeLeftLabel {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get amountLabel => _charge == null ? '' : Formatters.money(_charge!.amount);

  Future<void> start() async {
    await _read();
    _startClock();
  }

  /// Volta do segundo plano (FR-010): consulta já, sem esperar o próximo ciclo.
  Future<void> onResume() => _read();

  Future<void> _read() async {
    final error = await runCompact(pixArea, () => _server.pix(orderId), _apply);
    if (error != null) _onError(error);
  }

  void _startClock() {
    _clock?.cancel();
    _ticks = 0;
    _clock = _periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (isDisposed || !isAwaiting) return;
    if (_secondsLeft > 0) _secondsLeft--;
    _ticks++;
    notifyListeners();
    if (_ticks % pollEvery == 0 || _secondsLeft == 0) _read();
  }

  void _apply(PixCharge charge) {
    _charge = charge;
    _secondsLeft = charge.secondsLeft;
    _error = null;
    notifyListeners();
    if (charge.status.isFinal) _finish(charge);
  }

  /// Saída sozinha (US1): pago, recusado ou expirado → resultado; cancelado em outro lugar → sai.
  Future<void> _finish(PixCharge charge) async {
    if (_finishing) return;
    _finishing = true;
    _clock?.cancel();
    if (charge.status == PixStatus.cancelled) {
      _coordinator.exit(PaymentDestination.otherPayment);
      return;
    }
    Order? order;
    final error = await runBlocking(InterScreenTexts.pixResult, () => _server.order(orderId), (Order o) => order = o);
    if (isDisposed) return;
    if (error != null || order == null) {
      _finishing = false;
      if (error != null) _onError(error);
      return;
    }
    final destination = await _coordinator.showResult(order!);
    if (isDisposed) return;
    if (destination == PaymentDestination.renewPix) {
      await renew();
      return;
    }
    _coordinator.exit(destination ?? PaymentDestination.cart);
  }

  /// "Gerar novo Pix" (FR-008): código e prazo novos para o mesmo pedido.
  Future<void> renew() async {
    _busy = true;
    notifyListeners();
    final error = await runCompact(pixArea, () => _server.renew(orderId), (PixCharge c) {
      _finishing = false;
      _copied = false;
      _copyFailed = false;
      _apply(c);
      _startClock();
    });
    _busy = false;
    if (error != null) {
      _finishing = false;
      _onError(error);
    }
    notifyListeners();
  }

  /// "Copiar código" (FR-003): um toque; "Código copiado!" por 2 s; de novo, reinicia.
  Future<void> copy() async {
    final code = _charge?.code;
    if (code == null) return;
    final ok = await _server.copy(code);
    if (isDisposed) return;
    if (ok) {
      _copied = true;
      _copyFailed = false;
      _copiedTimer?.cancel();
      _copiedTimer = _once(copiedFor, () {
        _copied = false;
        notifyListeners();
      });
    } else {
      _copyFailed = true;
      _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.pixCopyFailed));
    }
    notifyListeners();
  }

  /// "Escolher outra forma de pagamento" (FR-009): confirma, cancela o Pix e volta ao pedido.
  Future<void> giveUp() async {
    if (_busy || !await _coordinator.confirmGiveUp() || isDisposed) return;
    _busy = true;
    notifyListeners();
    final error = await runCompact(pixArea, () => _server.cancel(orderId), (PixCharge c) {
      _finishing = true; // a saída é esta, não a do resultado
      _clock?.cancel();
      _charge = c;
    });
    _busy = false;
    notifyListeners();
    if (error == null) {
      _coordinator.exit(PaymentDestination.otherPayment);
    } else if (error.code == 'pix_already_paid') {
      // Pagou antes da desistência chegar: mostra o resultado aprovado.
      _finishing = false;
      await _read();
    } else {
      _onError(error);
    }
  }

  /// "Simular pagamento agora" (**Simulado**, só com o servidor em modo de demonstração).
  Future<void> simulateNow() async {
    if (_busy) return;
    _busy = true;
    notifyListeners();
    final error = await runCompact(pixArea, () => _server.settleDemo(orderId), _apply);
    _busy = false;
    if (error != null) {
      if (error.code == 'demo_disabled') {
        _demoAvailable = false;
        _coordinator.showMessage(AppMessageFactory.info(InterScreenTexts.pixDemoUnavailable));
      } else if (error.code == 'pix_not_awaiting') {
        await _read();
      } else {
        _onError(error);
      }
    }
    notifyListeners();
  }

  /// Seta de voltar: o Pix continua valendo (o pedido e o painel mostram "Ver Pix").
  void leave() => _coordinator.exit(null);

  void _onError(ApiException error) {
    _error = ErrorCatalog.resolve(error).title;
    notifyListeners();
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goCart || InterScreenAction.goMenu || InterScreenAction.goHome:
        leave();
      case _:
        break;
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _copiedTimer?.cancel();
    super.dispose();
  }

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Pagar com Pix', onBack: leave);

  PixQrCodeViewModel? get qr {
    final c = _charge;
    if (c == null) return null;
    return isAwaiting ? PixQrCodeFactory.awaiting(rows: c.qr.rows) : PixQrCodeFactory.inactive(rows: c.qr.rows);
  }

  ActionButtonViewModel get copyButton => ActionButtonFactory.primary(
        label: _copied ? InterScreenTexts.pixCopied : 'Copiar código',
        onPressed: copy,
        isEnabled: isAwaiting,
      );

  ActionButtonViewModel get giveUpButton => ActionButtonFactory.outline(
        label: 'Escolher outra forma de pagamento',
        icon: Icons.swap_horiz_rounded,
        onPressed: isAwaiting && !_busy ? giveUp : null,
      );

  /// Atalho de demonstração; some se o servidor disser que o modo está desligado.
  ActionButtonViewModel? get simulateButton => _demoAvailable && isAwaiting
      ? ActionButtonFactory.secondary(label: 'Simular pagamento agora', onPressed: simulateNow, isEnabled: !_busy)
      : null;
}
