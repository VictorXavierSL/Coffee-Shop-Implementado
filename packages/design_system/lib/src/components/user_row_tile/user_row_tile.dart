import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../status_badge/status_badge.dart';

/// Uma conta na lista de usuários ou de entregadores do Painel de ADM (026): nome, usuário,
/// e-mail e os selos de situação e papel. Todo texto vem do servidor e aparece como texto.
@immutable
class UserRowTileViewModel {
  const UserRowTileViewModel({required this.name, required this.subtitle, required this.badges, this.onTap});
  final String name;

  /// "@ana · ana@coffee.dev".
  final String subtitle;
  final List<StatusBadgeViewModel> badges;
  final VoidCallback? onTap;
}

abstract final class UserRowTileFactory {
  static UserRowTileViewModel make({
    required String name,
    required String username,
    required String email,
    required String status,
    required String role,
    bool locked = false,
    VoidCallback? onTap,
  }) =>
      UserRowTileViewModel(
        name: name,
        subtitle: '@$username · $email',
        badges: StatusBadgeFactory.forAccount(status: status, role: role, locked: locked),
        onTap: onTap,
      );
}

class UserRowTileComponent extends StatelessWidget {
  const UserRowTileComponent({super.key, required this.viewModel});
  final UserRowTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: vm.onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: c.primaryContainer,
                child: Text(vm.name.isEmpty ? '?' : vm.name.characters.first.toUpperCase(),
                    style: AppTypography.titleSmall.copyWith(color: c.primary)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vm.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                    Text(vm.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 4, runSpacing: 4, children: [for (final b in vm.badges) StatusBadgeComponent(viewModel: b)]),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
