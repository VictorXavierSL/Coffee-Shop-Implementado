import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_chats_view_model.dart';

class AdminChatsView extends StatefulWidget {
  const AdminChatsView({super.key, required this.viewModel});
  final AdminChatsViewModel viewModel;

  @override
  State<AdminChatsView> createState() => _AdminChatsViewState();
}

class _AdminChatsViewState extends State<AdminChatsView> {
  AdminChatsViewModel get vm => widget.viewModel;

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
                  AppTextFieldComponent(viewModel: vm.searchField),
                  const SizedBox(height: AppSpacing.sm),
                  if (tiles.isEmpty) Text(AdminChatsViewModel.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary)),
                  for (final t in tiles) ...[
                    AdminMenuTileComponent(viewModel: t),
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
