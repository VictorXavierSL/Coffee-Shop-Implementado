import 'dart:async';

/// Regra de tempo do loading (spec 004 FR-003, data-model: LoadingRule).
///
/// - Esperas de menos de [showAfter] (300 ms) não mostram nada (não "pisca").
/// - Quando aparece, fica pelo menos [minVisible] (600 ms); o resultado (sucesso ou erro) só é
///   devolvido depois disso, para não sobrepor o loading.
///
/// Usa só `Timer`: nos testes, o relógio é o do `fakeAsync`/`testWidgets` (injetável pela zona).
class LoadingGate {
  const LoadingGate({
    this.showAfter = const Duration(milliseconds: 300),
    this.minVisible = const Duration(milliseconds: 600),
  });

  final Duration showAfter;
  final Duration minVisible;

  /// Envio do pedido: aparece na hora e fica no mínimo 1,2 s (o cliente sempre vê o café
  /// sendo preparado depois de tocar em "Fazer pedido").
  static const placeOrder = LoadingGate(showAfter: Duration.zero, minVisible: Duration(milliseconds: 1200));

  /// Roda [action]; chama [onVisible] com `true` quando o loading deve aparecer e com `false`
  /// quando deve sumir (sempre antes de devolver o resultado).
  Future<T> run<T>(Future<T> Function() action,
      void Function(bool visible) onVisible) async {
    var shown = false;
    Completer<void>? minimum;
    final showTimer = Timer(showAfter, () {
      shown = true;
      minimum = Completer<void>();
      Timer(minVisible, minimum!.complete);
      onVisible(true);
    });
    try {
      return await action();
    } finally {
      showTimer.cancel();
      if (shown) {
        await minimum!.future;
        onVisible(false);
      }
    }
  }
}
