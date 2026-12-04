import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_orders_view_model.dart';

class AdminOrdersView extends StatefulWidget {
  const AdminOrdersView({super.key, required this.viewModel});
  final AdminOrdersViewModel viewModel;

  @override
  State<AdminOrdersView> createState() => _AdminOrdersViewState();
}

class _AdminOrdersViewState extends State<AdminOrdersView> {
  AdminOrdersViewModel get vm => widget.viewModel;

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
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  SegmentedControlComponent(viewModel: vm.filterControl),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final chip in vm.statusChips) ...[
                          SelectableChipComponent(viewModel: chip),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (tiles.isEmpty)
                    Text(AdminOrdersViewModel.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary)),
                  for (final t in tiles) ...[
                    OrderHistoryTileComponent(viewModel: t),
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
