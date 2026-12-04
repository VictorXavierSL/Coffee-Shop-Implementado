import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_menu_items_view_model.dart';

class AdminMenuItemsView extends StatefulWidget {
  const AdminMenuItemsView({super.key, required this.viewModel});
  final AdminMenuItemsViewModel viewModel;

  @override
  State<AdminMenuItemsView> createState() => _AdminMenuItemsViewState();
}

class _AdminMenuItemsViewState extends State<AdminMenuItemsView> {
  AdminMenuItemsViewModel get vm => widget.viewModel;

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
                  ActionButtonComponent(viewModel: vm.newButton),
                  const SizedBox(height: AppSpacing.sm),
                  for (final s in vm.shortcuts) ShortcutRowComponent(viewModel: s),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [for (final c in vm.filterChips) SelectableChipComponent(viewModel: c)],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (tiles.isEmpty)
                    Text(AdminMenuItemsViewModel.emptyText,
                        style: AppTypography.body.copyWith(color: context.colors.textSecondary)),
                  for (final t in tiles) ...[
                    AdminProductTileComponent(viewModel: t),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ),
            );
          },
        ),
      );
}
