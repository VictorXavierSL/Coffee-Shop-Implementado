import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Ação do cartão de entrega ("Pegar entrega", "Devolver", "Abrir").
@immutable
class DeliveryCardAction {
  const DeliveryCardAction({required this.label, required this.onTap, this.primary = false});
  final String label;
  final VoidCallback onTap;
  final bool primary;
}

/// Entrega no painel do entregador (028): título, linhas de detalhe (bairro, distância, itens,
/// espera; ou primeiro nome e endereço quando é dele), selos e ações. Todo texto vem como texto.
@immutable
class DeliveryCardViewModel {
  const DeliveryCardViewModel({
    required this.title,
    this.lines = const [],
    this.badges = const [],
    this.actions = const [],
    this.onTap,
  });
  final String title;
  final List<String> lines;

  /// "Designada pelo ADM", "Na porta"…
  final List<String> badges;
  final List<DeliveryCardAction> actions;
  final VoidCallback? onTap;
}

abstract final class DeliveryCardFactory {
  static DeliveryCardViewModel make({
    required String title,
    List<String> lines = const [],
    List<String> badges = const [],
    List<DeliveryCardAction> actions = const [],
    VoidCallback? onTap,
  }) =>
      DeliveryCardViewModel(title: title, lines: lines, badges: badges, actions: actions, onTap: onTap);
}

class DeliveryCardComponent extends StatelessWidget {
  const DeliveryCardComponent({super.key, required this.viewModel});
  final DeliveryCardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: context.withTapSound(TapKind.secundario, vm.onTap),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text(vm.title, style: AppTypography.title.copyWith(color: c.textPrimary))),
                if (vm.onTap != null) Icon(Icons.chevron_right_rounded, color: c.textSecondary),
              ]),
              if (vm.badges.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Wrap(spacing: AppSpacing.xxs, runSpacing: AppSpacing.xxs, children: [
                  for (final b in vm.badges)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
                      decoration: BoxDecoration(
                          color: c.primary.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(AppRadius.pill)),
                      child: Text(b, style: AppTypography.captionStrong.copyWith(color: c.textPrimary)),
                    ),
                ]),
              ],
              const SizedBox(height: AppSpacing.xs),
              for (final l in vm.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(l, style: AppTypography.body.copyWith(color: c.textBody)),
                ),
              if (vm.actions.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                  for (final a in vm.actions)
                    a.primary
                        ? FilledButton(
                            onPressed: a.onTap,
                            style: FilledButton.styleFrom(minimumSize: const Size(120, 48), backgroundColor: c.primary),
                            child: Text(a.label),
                          )
                        : OutlinedButton(
                            onPressed: a.onTap,
                            style: OutlinedButton.styleFrom(minimumSize: const Size(120, 48)),
                            child: Text(a.label),
                          ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
