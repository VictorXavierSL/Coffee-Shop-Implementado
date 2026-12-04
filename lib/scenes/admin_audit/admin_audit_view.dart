import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_audit_view_model.dart';

class AdminAuditView extends StatefulWidget {
  const AdminAuditView({super.key, required this.viewModel});
  final AdminAuditViewModel viewModel;

  @override
  State<AdminAuditView> createState() => _AdminAuditViewState();
}

class _AdminAuditViewState extends State<AdminAuditView> {
  AdminAuditViewModel get vm => widget.viewModel;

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
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  SegmentedControlComponent(viewModel: vm.periodControl),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        SelectableChipComponent(viewModel: vm.onlyMineChip),
                        const SizedBox(width: AppSpacing.sm),
                        for (final chip in vm.typeChips) ...[
                          SelectableChipComponent(viewModel: chip),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (tiles.isEmpty)
                    Text(AdminAuditViewModel.emptyText,
                        style: AppTypography.body.copyWith(color: context.colors.textSecondary)),
                  for (final t in tiles) ...[
                    AuditEntryTileComponent(viewModel: t),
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
