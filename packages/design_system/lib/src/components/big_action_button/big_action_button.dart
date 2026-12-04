import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Tom do botão grande: ação principal, sucesso, atenção ou perigo.
enum BigActionTone { primary, success, warning, danger }

/// Botão grande para usar na rua (028): no mínimo 64 de altura, ícone e texto, área de toque larga.
@immutable
class BigActionButtonViewModel {
  const BigActionButtonViewModel({required this.label, required this.icon, this.tone = BigActionTone.primary, this.onPressed});
  final String label;
  final IconData icon;
  final BigActionTone tone;

  /// `null` = desativado.
  final VoidCallback? onPressed;
}

abstract final class BigActionButtonFactory {
  static BigActionButtonViewModel make({
    required String label,
    required IconData icon,
    BigActionTone tone = BigActionTone.primary,
    VoidCallback? onPressed,
  }) =>
      BigActionButtonViewModel(label: label, icon: icon, tone: tone, onPressed: onPressed);
}

class BigActionButtonComponent extends StatelessWidget {
  const BigActionButtonComponent({super.key, required this.viewModel});
  final BigActionButtonViewModel viewModel;

  static const minHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final background = switch (vm.tone) {
      BigActionTone.primary => c.primary,
      BigActionTone.success => c.success,
      BigActionTone.warning => c.star,
      BigActionTone.danger => c.danger,
    };
    final foreground = vm.tone == BigActionTone.warning ? c.textPrimary : c.onPrimary;
    final enabled = vm.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: vm.label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minHeight, minWidth: double.infinity),
        child: Material(
          color: enabled ? background : c.border,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            onTap: context.withTapSound(vm.tone == BigActionTone.danger ? TapKind.destrutivo : TapKind.primario, vm.onPressed),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(vm.icon, size: 28, color: enabled ? foreground : c.textSecondary),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(vm.label,
                        textAlign: TextAlign.center,
                        style: AppTypography.headline.copyWith(color: enabled ? foreground : c.textSecondary, fontSize: 18)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
