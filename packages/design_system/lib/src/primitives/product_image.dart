import 'package:flutter/material.dart';

import 'coffee_art.dart';

/// Primitiva: foto de produto com fallback.
///
/// Aceita caminho de asset (`assets/...`) ou URL (`http...`). Se a imagem não
/// existir ou falhar, desenha um placeholder com a cor da marca — assim o
/// app funciona mesmo antes de as fotos do Figma serem exportadas.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.radius = 12,
    this.semanticLabel,
    this.showFallback = true,
  });

  final String? source;
  final double? width;
  final double? height;
  final double radius;
  final String? semanticLabel;

  /// `false` = sem foto não desenha nada (o fundo de quem chama aparece).
  final bool showFallback;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: height, child: _image(context)),
    );
  }

  Widget _image(BuildContext context) {
    final src = source;
    if (!showFallback && (src == null || src.isEmpty)) return const SizedBox.shrink();
    Widget fallback(BuildContext ctx, Object _, StackTrace? __) =>
        showFallback ? _Placeholder(semanticLabel ?? source) : const SizedBox.shrink();
    if (src == null || src.isEmpty) return _Placeholder(semanticLabel ?? source);
    if (src.startsWith('http')) {
      return Image.network(src, fit: BoxFit.cover, semanticLabel: semanticLabel, errorBuilder: fallback);
    }
    return Image.asset(src, fit: BoxFit.cover, semanticLabel: semanticLabel, errorBuilder: fallback);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.seed);

  final String? seed;

  /// Prévia 04: o café visto de cima, no lugar da foto.
  @override
  Widget build(BuildContext context) => CoffeeArt.forKey(seed);
}
