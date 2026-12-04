import 'package:flutter/foundation.dart';

/// QR Code do Pix (015 T013): a matriz vem pronta do servidor (`rows`, 1 = módulo escuro); o DS
/// só desenha. Sempre preto no branco, nos dois temas, com a margem branca exigida pelos leitores.
@immutable
class PixQrCodeViewModel {
  const PixQrCodeViewModel({
    required this.rows,
    this.size = 220,
    this.quietZoneModules = 4,
    this.semanticLabel = 'QR Code do Pix',
    this.isFaded = false,
  });

  /// Linhas da matriz, cada uma com o mesmo número de caracteres `0`/`1`.
  final List<String> rows;

  /// Lado do quadrado, em pontos (com a margem).
  final double size;

  /// Margem branca em módulos (o padrão do QR é 4).
  final int quietZoneModules;
  final String semanticLabel;

  /// Esmaecido (Pix expirado ou encerrado): continua visível, mas não convida a pagar.
  final bool isFaded;

  int get modules => rows.length;
}
