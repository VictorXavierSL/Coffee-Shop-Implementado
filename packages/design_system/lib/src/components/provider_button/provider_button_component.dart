import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'provider_button_view_model.dart';

/// Botão de provedor com contorno (sem logotipos de marca: letra "G" e ícone de maçã genérico).
class ProviderButtonComponent extends StatelessWidget {
  const ProviderButtonComponent({super.key, required this.viewModel});

  final ProviderButtonViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final mark = vm.kind == ProviderKind.google
        ? Text('G', style: AppTypography.title.copyWith(color: c.textPrimary))
        : Icon(Icons.apple_rounded, size: 22, color: c.textPrimary);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: vm.isLoading ? null : context.withTapSound(TapKind.primario, vm.onPressed),
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: c.surface,
          side: BorderSide(color: c.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        ),
        child: vm.isLoading
            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.primary))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 24, child: Center(child: mark)),
                  const SizedBox(width: AppSpacing.sm),
                  Text(vm.label, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                ],
              ),
      ),
    );
  }
}
