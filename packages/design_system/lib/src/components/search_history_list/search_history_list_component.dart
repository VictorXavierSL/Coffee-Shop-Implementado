import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'search_history_list_view_model.dart';

class SearchHistoryListComponent extends StatelessWidget {
  const SearchHistoryListComponent({super.key, required this.viewModel});

  final SearchHistoryListViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (viewModel.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: Text(viewModel.title, style: AppTypography.title.copyWith(color: c.textPrimary))),
            if (viewModel.onClear != null)
              TextButton(
                onPressed: context.withTapSound(TapKind.destrutivo, viewModel.onClear),
                child: Text('Limpar', style: AppTypography.titleSmall.copyWith(color: c.primary)),
              ),
          ],
        ),
        for (final entry in viewModel.entries)
          InkWell(
            onTap: viewModel.onSelected == null ? null : () => viewModel.onSelected!(entry),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(Icons.history_rounded, size: 18, color: c.textSecondary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(entry,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(color: c.textBody)),
                  ),
                  Icon(Icons.north_west_rounded, size: 16, color: c.textSecondary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
