import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import '../courier_home/courier_home_view_model.dart';
import 'courier_delivery_view_model.dart';

class CourierDeliveryView extends StatefulWidget {
  const CourierDeliveryView({super.key, required this.viewModel});
  final CourierDeliveryViewModel viewModel;

  @override
  State<CourierDeliveryView> createState() => _CourierDeliveryViewState();
}

class _CourierDeliveryViewState extends State<CourierDeliveryView> {
  CourierDeliveryViewModel get vm => widget.viewModel;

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
            final d = vm.delivery;
            final map = vm.map;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  if (d != null) ...[
                    Text('${d.customerFirstName ?? 'Cliente'} · ${d.district}',
                        style: AppTypography.headline.copyWith(color: c.textPrimary)),
                    if (d.address != null) Text(d.address!, style: AppTypography.body.copyWith(color: c.textBody)),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(spacing: AppSpacing.xxs, runSpacing: AppSpacing.xxs, children: [
                      StatusBadgeComponent(viewModel: StatusBadgeFactory.make(vm.statusLabel, StatusBadgeTone.info)),
                      if (d.assignedByAdmin)
                        StatusBadgeComponent(viewModel: StatusBadgeFactory.make('Designada pelo ADM', StatusBadgeTone.neutral)),
                      if (vm.simulated)
                        StatusBadgeComponent(
                            viewModel: StatusBadgeFactory.make(CourierHomeViewModel.simulatedText, StatusBadgeTone.warning)),
                      if (vm.pendingHere)
                        StatusBadgeComponent(viewModel: StatusBadgeFactory.make('Marcação guardada', StatusBadgeTone.warning)),
                    ]),
                  ],
                  if (map != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 220,
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.lg), child: SimpleMapComponent(viewModel: map)),
                    ),
                  ],
                  if (vm.itemLines.isNotEmpty) const AdminSectionTitle('Itens'),
                  for (final l in vm.itemLines) Text(l, style: AppTypography.body.copyWith(color: c.textBody)),
                  const SizedBox(height: AppSpacing.md),
                  for (final a in vm.actions) ...[
                    BigActionButtonComponent(viewModel: a),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ),
            );
          },
        ),
      );
}
