import 'package:flutter/material.dart';

import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../../illustrations/bean_glyph.dart';
import 'bean_scale_view_model.dart';

class BeanScaleComponent extends StatelessWidget {
  const BeanScaleComponent({super.key, required this.viewModel});

  final BeanScaleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: '${viewModel.label}: ${viewModel.valueLabel} de 5',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(viewModel.label, style: AppTypography.caption.copyWith(color: c.textSecondary)),
          ),
          for (var i = 0; i < 5; i++) ...[
            BeanGlyph.forIndex(viewModel.value, i),
            const SizedBox(width: 6),
          ],
          const SizedBox(width: 4),
          Text(viewModel.valueLabel, style: AppTypography.captionStrong.copyWith(color: c.textPrimary)),
        ],
      ),
    );
  }
}
