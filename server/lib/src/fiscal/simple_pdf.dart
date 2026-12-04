import 'dart:convert';
import 'dart:typed_data';

/// Gerador de PDF mínimo (018): páginas com texto (Helvetica, WinAnsi), linhas e retângulos
/// cheios. Sem JavaScript, formulários nem links (R6). Usado no lugar do pacote `pdf`, que exige
/// uma versão do `qr` incompatível com a do Pix (decisão registrada no README).
class SimplePdf {
  SimplePdf({this.width = 226, this.height = 600});

  /// 80 mm ≈ 226 pt (cupom).
  final double width;
  final double height;
  final _ops = StringBuffer();

  /// Texto com o topo em [top] (medido de cima para baixo).
  void text(double x, double top, String s, {double size = 8, bool bold = false}) {
    final y = height - top - size;
    _ops.write('BT /${bold ? 'F2' : 'F1'} ${_n(size)} Tf ${_n(x)} ${_n(y)} Td (${_literal(s)}) Tj ET\n');
  }

  /// Texto centralizado (largura estimada da Helvetica).
  void centered(double top, String s, {double size = 8, bool bold = false}) {
    final w = s.length * size * 0.5;
    text(((width - w) / 2).clamp(4, width), top, s, size: size, bold: bold);
  }

  void line(double top) => _ops.write('0.5 w 8 ${_n(height - top)} m ${_n(width - 8)} ${_n(height - top)} l S\n');

  void box(double x, double top, double w, double h) =>
      _ops.write('${_n(x)} ${_n(height - top - h)} ${_n(w)} ${_n(h)} re f\n');

  Uint8List bytes() {
    final content = latin1.encode(_ops.toString());
    final objects = <String>[
      '<< /Type /Catalog /Pages 2 0 R >>',
      '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${_n(width)} ${_n(height)}] '
          '/Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>',
    ];
    final out = BytesBuilder();
    final offsets = <int>[];
    void add(String s) => out.add(latin1.encode(s));
    add('%PDF-1.4\n');
    for (var i = 0; i < objects.length; i++) {
      offsets.add(out.length);
      add('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
    }
    offsets.add(out.length);
    add('6 0 obj\n<< /Length ${content.length} >>\nstream\n');
    out.add(content);
    add('\nendstream\nendobj\n');
    final xref = out.length;
    add('xref\n0 7\n0000000000 65535 f \n');
    for (final o in offsets) {
      add('${o.toString().padLeft(10, '0')} 00000 n \n');
    }
    add('trailer\n<< /Size 7 /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
    return out.toBytes();
  }

  static String _n(double v) => v.toStringAsFixed(2);

  /// Cadeia literal do PDF em WinAnsi: escapa `\ ( )`; fora do Latin-1 vira `?`.
  static String _literal(String s) {
    const extra = {'—': 0x97, '–': 0x96, '•': 0x95, '“': 0x93, '”': 0x94, '‘': 0x91, '’': 0x92, '…': 0x85};
    final b = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      final code = extra[ch] ?? (rune < 256 ? rune : 0x3F);
      if (code == 0x5C || code == 0x28 || code == 0x29) {
        b.write(r'\' + ch);
      } else if (code < 32 || code > 126) {
        b
          ..write(r'\')
          ..write(code.toRadixString(8).padLeft(3, '0'));
      } else {
        b.writeCharCode(code);
      }
    }
    return b.toString();
  }
}
