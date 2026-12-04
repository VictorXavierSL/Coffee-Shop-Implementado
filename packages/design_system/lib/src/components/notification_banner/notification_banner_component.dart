import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'notification_banner_view_model.dart';

/// O cartão do aviso curto. Quem mostra, conta os 4 s e enfileira é o app (`AppNavigator`).
class NotificationBannerComponent extends StatelessWidget {
  const NotificationBannerComponent({super.key, required this.viewModel});

  final NotificationBannerViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Semantics(
      liveRegion: true,
      button: vm.onTap != null,
      child: Material(
        color: c.surface,
        elevation: 6,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          key: const ValueKey('notification_banner'),
          onTap: vm.onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.xs, AppSpacing.sm),
            child: Row(
              children: [
                Icon(vm.icon, color: c.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vm.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                      Text(vm.body,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(color: c.textSecondary)),
                    ],
                  ),
                ),
                if (vm.extraLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
                    decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(AppRadius.lg)),
                    child: Text(vm.extraLabel!, style: AppTypography.tiny.copyWith(color: c.onPrimary)),
                  ),
                // Sem `tooltip`: o aviso fica acima do Navigator (no `builder` do app), onde não há
                // `Overlay`, e o tooltip quebrava a tela inteira.
                if (vm.onDismiss != null)
                  Semantics(
                    button: true,
                    label: 'Fechar aviso',
                    excludeSemantics: true,
                    child: IconButton(
                      key: const ValueKey('notification_banner_close'),
                      onPressed: vm.onDismiss,
                      icon: Icon(Icons.close_rounded, size: 18, color: c.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
