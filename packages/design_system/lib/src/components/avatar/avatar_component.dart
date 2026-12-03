import 'package:flutter/material.dart';

import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'avatar_view_model.dart';

class AvatarComponent extends StatelessWidget {
  const AvatarComponent({super.key, required this.viewModel});

  final AvatarViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = viewModel.size.diameter;
    final image = viewModel.image;
    return Semantics(
      label: viewModel.semanticLabel ?? viewModel.initials,
      image: true,
      child: Container(
        width: d,
        height: d,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.primaryContainer,
          border: Border.all(color: c.crema, width: d > 60 ? 3 : 2),
        ),
        alignment: Alignment.center,
        child: image == null
            ? Text(
                viewModel.initials,
                style: AppTypography.headline.copyWith(color: c.onPrimaryContainer, fontSize: d * 0.36),
              )
            : Image(
                image: image,
                width: d,
                height: d,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  viewModel.initials,
                  style: AppTypography.headline.copyWith(color: c.onPrimaryContainer, fontSize: d * 0.36),
                ),
              ),
      ),
    );
  }
}
