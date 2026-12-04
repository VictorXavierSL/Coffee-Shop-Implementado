import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'my_coupons_view_model.dart';

class MyCouponsView extends StatefulWidget {
  const MyCouponsView({super.key, required this.viewModel});
  final MyCouponsViewModel viewModel;

  @override
  State<MyCouponsView> createState() => _MyCouponsViewState();
}

class _MyCouponsViewState extends State<MyCouponsView> {
  MyCouponsViewModel get vm => widget.viewModel;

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
            final title = AppTypography.titleSmall.copyWith(color: c.textPrimary);
            final muted = AppTypography.body.copyWith(color: c.textSecondary);
            Widget section(String label, List<CouponTileViewModel> tiles, String empty) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: title),
                    const SizedBox(height: AppSpacing.xs),
                    if (tiles.isEmpty) Text(empty, style: muted),
                    for (final t in tiles) ...[
                      CouponTileComponent(viewModel: t),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                );
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  section('Disponíveis', vm.availableTiles, MyCouponsViewModel.emptyAvailable),
                  const SizedBox(height: AppSpacing.lg),
                  section('Usados e expirados', vm.historyTiles, MyCouponsViewModel.emptyHistory),
                ],
              ),
            );
          },
        ),
      );
}
