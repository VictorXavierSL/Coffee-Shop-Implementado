import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_users_view_model.dart';

class AdminUsersView extends StatefulWidget {
  const AdminUsersView({super.key, required this.viewModel});
  final AdminUsersViewModel viewModel;

  @override
  State<AdminUsersView> createState() => _AdminUsersViewState();
}

class _AdminUsersViewState extends State<AdminUsersView> {
  AdminUsersViewModel get vm => widget.viewModel;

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
                  AppTextFieldComponent(viewModel: vm.searchField),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [for (final c in vm.filterChips) SelectableChipComponent(viewModel: c)],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (tiles.isEmpty) Text(vm.emptyText, style: AppTypography.body.copyWith(color: context.colors.textSecondary)),
                  for (final t in tiles) ...[
                    UserRowTileComponent(viewModel: t),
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
