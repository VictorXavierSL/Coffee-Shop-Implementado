import 'package:flutter/material.dart';

import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../../illustrations/profile_mug_painter.dart';
import 'profile_mug_view_model.dart';

/// Caneca vista de cima com a foto recortada em círculo (recorte central, `BoxFit.cover`).
class ProfileMugComponent extends StatelessWidget {
  const ProfileMugComponent({super.key, required this.viewModel});

  final ProfileMugViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final size = Size(vm.size * 1.2, vm.size);
    final surface = ProfileMugPainter.surfaceRect(size);
    final initials = Center(
      child: Text(vm.initials,
          style: AppTypography.headline.copyWith(color: c.milk, fontSize: surface.width * 0.34)),
    );
    final mug = SizedBox.fromSize(
      size: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: ProfileMugPainter(
                ceramic: c.porcelain,
                ceramicLine: c.porcelainLine,
                crema: c.crema,
                coffee: c.coffee,
                shadow: Colors.black26,
              ),
            ),
          ),
          Positioned.fromRect(
            rect: surface,
            child: ClipOval(
              key: const ValueKey('profile_mug_surface'),
              child: vm.image == null
                  ? ColoredBox(color: c.coffeeDeep, child: initials)
                  : Image(
                      image: vm.image!,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (_, __, ___) => ColoredBox(color: c.coffeeDeep, child: initials),
                    ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: vm.semanticLabel,
      image: true,
      excludeSemantics: true,
      button: vm.onTap != null,
      child: vm.onTap == null ? mug : GestureDetector(onTap: vm.onTap, child: mug),
    );
  }
}
