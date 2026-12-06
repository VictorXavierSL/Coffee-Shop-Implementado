import 'dart:math';

final _r = Random.secure();

/// UUID v4 (marcações do entregador e mensagens do chat pedem esse formato).
String uuid() {
  final b = List<int>.generate(16, (_) => _r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int i, int j) => b.sublist(i, j).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
}
