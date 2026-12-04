import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'simple_map_view_model.dart';

/// Mapa simplificado desenhado com [CustomPainter] (sem imagens nem rede).
class SimpleMapComponent extends StatelessWidget {
  const SimpleMapComponent({super.key, required this.viewModel});

  final SimpleMapViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Semantics(
      label: vm.destination == null ? 'Mapa simplificado: ${vm.storeLabel}' : 'Mapa simplificado da entrega',
      child: Container(
        color: c.surfaceVariant,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _SimpleMapPainter(
                  vm: vm,
                  grid: c.border.withValues(alpha: 0.5),
                  route: c.primary,
                  store: c.coffeeDeep,
                  destination: c.success,
                  courier: c.primary,
                  halo: c.surface,
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.sm,
              top: AppSpacing.sm,
              child: _Tag(text: vm.storeLabel),
            ),
            if (vm.notice != null)
              Positioned(
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                bottom: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: c.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.map_outlined, size: 18, color: c.textSecondary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(vm.notice!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                      ),
                      if (vm.onRetry != null)
                        TextButton(onPressed: vm.onRetry, child: const Text('Tentar de novo')),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(text, style: AppTypography.caption.copyWith(color: c.textPrimary)),
    );
  }
}

class _SimpleMapPainter extends CustomPainter {
  _SimpleMapPainter({
    required this.vm,
    required this.grid,
    required this.route,
    required this.store,
    required this.destination,
    required this.courier,
    required this.halo,
  });

  final SimpleMapViewModel vm;
  final Color grid, route, store, destination, courier, halo;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final all = <GeoXY>[vm.store, if (vm.destination != null) vm.destination!, ...vm.route, if (vm.courier != null) vm.courier!];
    var minLat = all.map((p) => p.lat).reduce(math.min), maxLat = all.map((p) => p.lat).reduce(math.max);
    var minLng = all.map((p) => p.lng).reduce(math.min), maxLng = all.map((p) => p.lng).reduce(math.max);
    // Pelo menos ~500 m de janela, para a loja sozinha ficar no centro.
    const minSpan = 0.005;
    if (maxLat - minLat < minSpan) {
      final mid = (maxLat + minLat) / 2;
      minLat = mid - minSpan / 2;
      maxLat = mid + minSpan / 2;
    }
    if (maxLng - minLng < minSpan) {
      final mid = (maxLng + minLng) / 2;
      minLng = mid - minSpan / 2;
      maxLng = mid + minSpan / 2;
    }
    const pad = 36.0;
    final w = size.width - pad * 2, h = size.height - pad * 2;
    final scale = math.min(w / (maxLng - minLng), h / (maxLat - minLat));
    final dx = pad + (w - (maxLng - minLng) * scale) / 2;
    final dy = pad + (h - (maxLat - minLat) * scale) / 2;
    Offset at(GeoXY p) => Offset(dx + (p.lng - minLng) * scale, dy + (maxLat - p.lat) * scale);

    if (vm.route.length >= 2) {
      final path = Path()..moveTo(at(vm.route.first).dx, at(vm.route.first).dy);
      for (final p in vm.route.skip(1)) {
        path.lineTo(at(p).dx, at(p).dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = route
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }

    void dot(GeoXY p, Color color, double r) {
      canvas.drawCircle(at(p), r + 3, Paint()..color = halo);
      canvas.drawCircle(at(p), r, Paint()..color = color);
    }

    dot(vm.store, store, 9);
    if (vm.destination != null) dot(vm.destination!, destination, 8);
    if (vm.courier != null) dot(vm.courier!, courier, 7);
  }

  @override
  bool shouldRepaint(_SimpleMapPainter old) => old.vm != vm || old.route != route;
}
