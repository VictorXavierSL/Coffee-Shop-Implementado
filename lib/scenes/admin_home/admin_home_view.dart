import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_home_view_model.dart';

class AdminHomeView extends StatefulWidget {
  const AdminHomeView({super.key, required this.viewModel});
  final AdminHomeViewModel viewModel;

  @override
  State<AdminHomeView> createState() => _AdminHomeViewState();
}

class _AdminHomeViewState extends State<AdminHomeView> {
  static const maxWidth = 480.0;
  static const tileHeight = 112.0;

  AdminHomeViewModel get vm => widget.viewModel;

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
            final stats = vm.stats;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              // Painel compacto (dono, 2026-12-04): largura máxima de 480 e índices 2 x 2 baixos.
              body: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: maxWidth),
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      if (stats.isNotEmpty) ...[
                        GridView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: AppSpacing.xs,
                            crossAxisSpacing: AppSpacing.xs,
                            mainAxisExtent: tileHeight,
                          ),
                          children: [for (final s in stats) StatTileComponent(viewModel: s)],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(vm.updatedLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      for (final m in vm.menu) ...[
                        AdminMenuTileComponent(viewModel: m),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      ShortcutRowComponent(viewModel: vm.logoutRow),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
}
