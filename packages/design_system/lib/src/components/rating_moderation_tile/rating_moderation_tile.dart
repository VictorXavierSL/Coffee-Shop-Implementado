import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../status_badge/status_badge.dart';

/// Uma ação da linha de moderação.
@immutable
class RatingModerationAction {
  const RatingModerationAction({required this.label, required this.onTap, this.destructive = false});
  final String label;
  final VoidCallback onTap;
  final bool destructive;
}

/// Avaliação na moderação do Painel de ADM (026 US5): quem, nota, comentário (texto puro), selos
/// (Bloqueada, Em destaque) e as ações permitidas.
@immutable
class RatingModerationTileViewModel {
  const RatingModerationTileViewModel({
    required this.title,
    required this.meta,
    required this.stars,
    required this.badges,
    required this.actions,
    this.comment,
    this.blockReason,
  });
  final String title;

  /// "Ana S. · 04/12".
  final String meta;
  final int stars;
  final String? comment;

  /// "Motivo interno: ..." (só no ADM).
  final String? blockReason;
  final List<StatusBadgeViewModel> badges;
  final List<RatingModerationAction> actions;
}

abstract final class RatingModerationTileFactory {
  static RatingModerationTileViewModel make({
    required String title,
    required String author,
    required String date,
    required int stars,
    String? comment,
    bool blocked = false,
    bool featured = false,
    String? blockReason,
    List<RatingModerationAction> actions = const [],
  }) =>
      RatingModerationTileViewModel(
        title: title,
        meta: '$author · $date',
        stars: stars,
        comment: comment,
        blockReason: blocked && blockReason != null ? 'Motivo interno: $blockReason' : null,
        badges: [
          if (blocked) StatusBadgeFactory.make('Bloqueada', StatusBadgeTone.danger),
          if (featured) StatusBadgeFactory.make('Em destaque', StatusBadgeTone.success),
        ],
        actions: actions,
      );
}

class RatingModerationTileComponent extends StatelessWidget {
  const RatingModerationTileComponent({super.key, required this.viewModel});
  final RatingModerationTileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(vm.title, style: AppTypography.titleSmall.copyWith(color: c.textPrimary))),
              for (var i = 0; i < 5; i++) Icon(i < vm.stars ? Icons.star_rounded : Icons.star_border_rounded, size: 16, color: c.star),
            ],
          ),
          Text(vm.meta, style: AppTypography.caption.copyWith(color: c.textSecondary)),
          if (vm.badges.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(spacing: 4, children: [for (final b in vm.badges) StatusBadgeComponent(viewModel: b)]),
          ],
          if (vm.comment != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(vm.comment!, style: AppTypography.body.copyWith(color: c.textPrimary)),
          ],
          if (vm.blockReason != null) ...[
            const SizedBox(height: 2),
            Text(vm.blockReason!, style: AppTypography.caption.copyWith(color: c.danger)),
          ],
          if (vm.actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final a in vm.actions)
                  TextButton(
                    onPressed: a.onTap,
                    child: Text(a.label, style: AppTypography.captionStrong.copyWith(color: a.destructive ? c.danger : c.primary)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
