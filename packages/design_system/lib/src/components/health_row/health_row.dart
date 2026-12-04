import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Cor do serviço: verde (ok), amarelo (lento ou plano B) ou vermelho (fora).
enum HealthTone { ok, warning, down }

/// Uma linha do status do servidor (027 US3). A cor vem sempre com o texto ("No ar", "Lento",
/// "Usando plano B", "Fora do ar"), para não depender só da cor (FR-007).
@immutable
class HealthRowViewModel {
  const HealthRowViewModel({required this.label, required this.stateText, required this.tone, this.detail});
  final String label;
  final String stateText;
  final HealthTone tone;

  /// "120 ms · simulado", "24 h: 2 vezes no plano B".
  final String? detail;
}

abstract final class HealthRowFactory {
  /// Pelo estado da API (`ok`, `slow`, `fallback`, `down`).
  static HealthRowViewModel make({required String label, required String state, int? latencyMs, bool simulated = false, String? extra}) {
    final (text, tone) = switch (state) {
      'ok' => ('No ar', HealthTone.ok),
      'slow' => ('Lento', HealthTone.warning),
      'fallback' => ('Usando plano B', HealthTone.warning),
      _ => ('Fora do ar', HealthTone.down),
    };
    final parts = [
      if (latencyMs != null) '$latencyMs ms',
      if (simulated) 'simulado',
      if (extra != null) extra,
    ];
    return HealthRowViewModel(label: label, stateText: text, tone: tone, detail: parts.isEmpty ? null : parts.join(' · '));
  }
}

class HealthRowComponent extends StatelessWidget {
  const HealthRowComponent({super.key, required this.viewModel});
  final HealthRowViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final color = switch (vm.tone) {
      HealthTone.ok => c.success,
      HealthTone.warning => c.star,
      HealthTone.down => c.danger,
    };
    return Semantics(
      label: '${vm.label}: ${vm.stateText}${vm.detail == null ? '' : ', ${vm.detail}'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vm.label, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                  if (vm.detail != null) Text(vm.detail!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(AppRadius.pill)),
              child: Text(vm.stateText, style: AppTypography.captionStrong.copyWith(color: c.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}
