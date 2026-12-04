import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Uma posição do ranking: nome (texto vindo do banco, sempre como texto), detalhe e o número
/// principal ("12 un.", "4,8 ★").
@immutable
class RankingEntry {
  const RankingEntry({required this.title, required this.detail, required this.value, this.onTap});
  final String title;
  final String detail;
  final String value;
  final VoidCallback? onTap;
}

/// Ranking do dashboard (027 US1 e US2): mais pedidos, mais bem avaliados ou bairros.
@immutable
class RankingListViewModel {
  const RankingListViewModel({required this.title, required this.entries, required this.emptyText, this.subtitle});
  final String title;
  final String? subtitle;
  final List<RankingEntry> entries;
  final String emptyText;
}

abstract final class RankingListFactory {
  static RankingListViewModel make({
    required String title,
    required List<RankingEntry> entries,
    String emptyText = 'Nada neste período.',
    String? subtitle,
  }) =>
      RankingListViewModel(title: title, entries: entries, emptyText: emptyText, subtitle: subtitle);
}

class RankingListComponent extends StatelessWidget {
  const RankingListComponent({super.key, required this.viewModel});
  final RankingListViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(vm.title, style: AppTypography.title.copyWith(color: c.textPrimary)),
          if (vm.subtitle != null) Text(vm.subtitle!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
          const SizedBox(height: AppSpacing.xs),
          if (vm.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(vm.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary)),
            ),
          for (final (i, e) in vm.entries.indexed)
            Semantics(
              button: e.onTap != null,
              label: '${i + 1}º ${e.title}, ${e.detail}, ${e.value}',
              excludeSemantics: true,
              child: InkWell(
                onTap: e.onTap,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i < 3 ? c.primary : c.surfaceVariant,
                          shape: BoxShape.circle,
                        ),
                        child: Text('${i + 1}',
                            style: AppTypography.captionStrong.copyWith(color: i < 3 ? c.onPrimary : c.textPrimary)),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                            Text(e.detail, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(e.value, style: AppTypography.titleSmall.copyWith(color: c.primary)),
                      if (e.onTap != null) Icon(Icons.chevron_right_rounded, size: 18, color: c.textSecondary),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
