import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'courier_home_view_model.dart';

class CourierHomeView extends StatefulWidget {
  const CourierHomeView({super.key, required this.viewModel});
  final CourierHomeViewModel viewModel;

  @override
  State<CourierHomeView> createState() => _CourierHomeViewState();
}

class _CourierHomeViewState extends State<CourierHomeView> {
  CourierHomeViewModel get vm => widget.viewModel;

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
            Widget note(String text, {bool strong = false}) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(text,
                      style: (strong ? AppTypography.captionStrong : AppTypography.caption).copyWith(color: c.textSecondary)),
                );
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: RefreshIndicator(
                onRefresh: vm.refresh,
                child: AdminPage(
                  children: [
                    if (vm.simulated)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: StatusBadgeComponent(
                            viewModel: StatusBadgeFactory.make(CourierHomeViewModel.simulatedText, StatusBadgeTone.warning)),
                      ),
                    if (vm.locationNotice != null) note(vm.locationNotice!),
                    if (vm.offline) note(CourierHomeViewModel.offlineText, strong: true),
                    const AdminSectionTitle('Minhas entregas'),
                    if (vm.mine.isEmpty) note(CourierHomeViewModel.emptyMine),
                    for (final card in vm.myCards) ...[
                      DeliveryCardComponent(viewModel: card),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    if (vm.canStart) ...[
                      const SizedBox(height: AppSpacing.xs),
                      BigActionButtonComponent(viewModel: vm.startButton),
                    ],
                    const AdminSectionTitle('Disponíveis'),
                    if (vm.available.isEmpty) note(CourierHomeViewModel.emptyAvailable),
                    for (final card in vm.availableCards) ...[
                      DeliveryCardComponent(viewModel: card),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    ShortcutRowComponent(viewModel: vm.logoutRow),
                  ],
                ),
              ),
            );
          },
        ),
      );
}
