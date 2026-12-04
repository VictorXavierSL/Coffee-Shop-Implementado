import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_reviews_view_model.dart';

class AdminReviewsView extends StatefulWidget {
  const AdminReviewsView({super.key, required this.viewModel});
  final AdminReviewsViewModel viewModel;

  @override
  State<AdminReviewsView> createState() => _AdminReviewsViewState();
}

class _AdminReviewsViewState extends State<AdminReviewsView> {
  AdminReviewsViewModel get vm => widget.viewModel;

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
            final tiles = vm.tiles;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  if (tiles.isEmpty)
                    Text(AdminReviewsViewModel.emptyText, style: AppTypography.body.copyWith(color: context.colors.textSecondary)),
                  for (final t in tiles) ...[
                    ReviewQueueTileComponent(viewModel: t),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ),
            );
          },
        ),
      );
}
