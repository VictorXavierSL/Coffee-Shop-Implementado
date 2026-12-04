import 'package:flutter/material.dart';

import '../../foundations/app_theme.dart';

/// Cinco estrelas para a nota [value] (meia estrela a partir de ,5).
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.value, this.size = 14});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            value - i >= 1
                ? Icons.star_rounded
                : value - i >= .5
                    ? Icons.star_half_rounded
                    : Icons.star_border_rounded,
            size: size,
            color: c.star,
          ),
      ],
    );
  }
}
