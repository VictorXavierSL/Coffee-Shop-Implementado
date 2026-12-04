import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import 'pix_qr_code_view_model.dart';

/// Desenha a matriz do QR com `CustomPainter`. Cores fixas preto/branco (não seguem o tema):
/// QR claro sobre fundo escuro falha em muitos leitores.
class PixQrCodeComponent extends StatelessWidget {
  const PixQrCodeComponent({super.key, required this.viewModel});

  final PixQrCodeViewModel viewModel;

  static const dark = Color(0xFF000000);
  static const light = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return Semantics(
      image: true,
      label: vm.semanticLabel,
      child: AnimatedOpacity(
        opacity: vm.isFaded ? 0.25 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          width: vm.size,
          height: vm.size,
          decoration: BoxDecoration(
            color: light,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: CustomPaint(painter: _QrPainter(vm.rows, vm.quietZoneModules)),
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.rows, this.quiet);
  final List<String> rows;
  final int quiet;

  @override
  void paint(Canvas canvas, Size size) {
    final n = rows.length;
    if (n == 0) return;
    final module = size.shortestSide / (n + quiet * 2);
    final origin = (size.shortestSide - module * n) / 2;
    final paint = Paint()
      ..color = PixQrCodeComponent.dark
      ..isAntiAlias = false;
    for (var y = 0; y < n; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        if (row.codeUnitAt(x) != 0x31) continue;
        // Meio ponto a mais em cada módulo: sem frestas entre vizinhos em telas de densidade fracionária.
        canvas.drawRect(
          Rect.fromLTWH(origin + x * module, origin + y * module, module + 0.5, module + 0.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.rows != rows || old.quiet != quiet;
}
