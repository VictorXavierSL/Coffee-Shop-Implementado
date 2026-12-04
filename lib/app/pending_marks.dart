import 'dart:math';

import 'package:core/core.dart';

/// Marcação do entregador guardada no aparelho (028 FR-011, T012).
typedef PendingMark = ({String orderId, String markId, CourierMarkKind kind, DateTime at});

/// Fila local das marcações sem internet: cada marcação ganha um id único e a hora real na hora do
/// toque. O envio segue a ordem; sem rede, para e tenta de novo depois. O servidor aceita cada id uma
/// vez, então reenviar não marca duas vezes. Fica em memória enquanto o app está aberto.
class PendingMarks {
  PendingMarks({Random? random, DateTime Function()? now})
      : _random = random ?? Random.secure(),
        _now = now ?? DateTime.now;

  final Random _random;
  final DateTime Function() _now;
  final _queue = <PendingMark>[];

  List<PendingMark> get items => List.unmodifiable(_queue);
  bool get isEmpty => _queue.isEmpty;
  bool hasFor(String orderId) => _queue.any((m) => m.orderId == orderId);

  /// UUID v4 (o formato que o servidor pede).
  String newId() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  /// Registra a marcação agora (id e hora do toque).
  PendingMark add(String orderId, CourierMarkKind kind) {
    final mark = (orderId: orderId, markId: newId(), kind: kind, at: _now().toUtc());
    _queue.add(mark);
    return mark;
  }

  /// Envia na ordem. Devolve as entregas atualizadas e os erros que não são de rede (a marcação
  /// recusada sai da fila e o erro volta para a tela). Sem rede, para e deixa o resto na fila.
  Future<({List<CourierDelivery> sent, List<(PendingMark, ApiException)> refused, bool offline})> flush(
      Future<CourierDelivery> Function(PendingMark mark) send) async {
    final sent = <CourierDelivery>[];
    final refused = <(PendingMark, ApiException)>[];
    while (_queue.isNotEmpty) {
      final mark = _queue.first;
      try {
        sent.add(await send(mark));
        _queue.removeAt(0);
      } on ApiException catch (e) {
        if (isOffline(e)) return (sent: sent, refused: refused, offline: true);
        _queue.removeAt(0);
        refused.add((mark, e));
      }
    }
    return (sent: sent, refused: refused, offline: false);
  }

  /// Falha de rede ou servidor fora: guarda e tenta depois.
  static bool isOffline(ApiException e) => e.isNoInternet || e.isServerDown;
}
