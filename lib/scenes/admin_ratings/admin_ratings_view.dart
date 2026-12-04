import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_ratings_view_model.dart';

class AdminRatingsView extends StatefulWidget {
  const AdminRatingsView({super.key, required this.viewModel});
  final AdminRatingsViewModel viewModel;

  @override
  State<AdminRatingsView> createState() => _AdminRatingsViewState();
}

class _AdminRatingsViewState extends State<AdminRatingsView> {
  AdminRatingsViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final c = context.colors;
            final tiles = vm.tiles;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  Text(AdminRatingsViewModel.policy, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [for (final chip in vm.filterChips) SelectableChipComponent(viewModel: chip)],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (tiles.isEmpty) Text(AdminRatingsViewModel.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary)),
                  for (final t in tiles) ...[
                    RatingModerationTileComponent(viewModel: t),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  if (vm.hasMore) ActionButtonComponent(viewModel: vm.moreButton),
                ],
              ),
            );
          },
        ),
      );
}
