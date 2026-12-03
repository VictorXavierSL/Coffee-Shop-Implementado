import 'package:flutter/widgets.dart';

/// Cores de um saco de grãos.
@immutable
class BeanBagStyle {
  const BeanBagStyle({required this.body, required this.trim});

  final Color body;
  final Color trim;
}

/// Registro `chave → saco` (006 research R9). O servidor manda a chave da arte do grão
/// (`bag_classic`, `bag_light`, `bag_dark`); chave desconhecida ou ausente usa o padrão. Trocar o
/// desenho de uma chave é trocar o registro, sem mexer nas cenas.
abstract final class BeanBagRegistry {
  static const defaultKey = 'bag_classic';

  static final Map<String, BeanBagStyle> _styles = {
    'bag_classic': const BeanBagStyle(body: Color(0xFFB98A5E), trim: Color(0xFF8B5E3C)),
    'bag_light': const BeanBagStyle(body: Color(0xFFD9B98F), trim: Color(0xFFA77B52)),
    'bag_dark': const BeanBagStyle(body: Color(0xFF8B5E3C), trim: Color(0xFF5A3420)),
  };

  static Iterable<String> get keys => _styles.keys;

  static BeanBagStyle of(String? key) => _styles[key] ?? _styles[defaultKey]!;

  /// Registra (ou troca) o saco de [key].
  static void register(String key, BeanBagStyle style) => _styles[key] = style;
}

/// Saco de grãos do card "GRÃO" do detalhe (prévia 04).
class BeanBagArt extends StatelessWidget {
  const BeanBagArt({super.key, this.artKey, this.size = 56});

  final String? artKey;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _BagPainter(BeanBagRegistry.of(artKey)),
      );
}

class _BagPainter extends CustomPainter {
  _BagPainter(this.style);

  final BeanBagStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = Path()
      ..moveTo(w * .28, h * .22)
      ..quadraticBezierTo(w * .12, h * .55, w * .18, h * .9)
      ..quadraticBezierTo(w * .5, h * .98, w * .82, h * .9)
      ..quadraticBezierTo(w * .88, h * .55, w * .72, h * .22)
      ..close();
    canvas.drawPath(body, Paint()..color = style.body);
    // Boca dobrada e amarração.
    final top = Path()
      ..moveTo(w * .26, h * .1)
      ..lineTo(w * .74, h * .1)
      ..lineTo(w * .7, h * .24)
      ..lineTo(w * .3, h * .24)
      ..close();
    canvas.drawPath(top, Paint()..color = style.body);
    final trim = Paint()
      ..color = style.trim
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .045
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * .3, h * .25), Offset(w * .7, h * .25), trim);
    // Grão desenhado na frente do saco.
    final bean = Rect.fromCenter(center: Offset(w * .5, h * .6), width: w * .2, height: h * .26);
    canvas.drawOval(bean, Paint()..color = style.trim);
    canvas.drawLine(
      Offset(w * .5, bean.top + h * .03),
      Offset(w * .5, bean.bottom - h * .03),
      Paint()
        ..color = style.body
        ..strokeWidth = w * .03,
    );
  }

  @override
  bool shouldRepaint(_BagPainter old) => old.style != style;
}
