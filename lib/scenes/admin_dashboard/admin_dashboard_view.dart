import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_dashboard_view_model.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key, required this.viewModel});
  final AdminDashboardViewModel viewModel;

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  AdminDashboardViewModel get vm => widget.viewModel;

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
            final summary = vm.summaryCard, chart = vm.chart, most = vm.mostOrdered, best = vm.bestRated;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [for (final chip in vm.periodChips) SelectableChipComponent(viewModel: chip)],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (vm.isEmpty) ...[
                    Text(AdminDashboardViewModel.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary)),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (summary != null) MoneySummaryCardComponent(viewModel: summary),
                  const SizedBox(height: AppSpacing.xs),
                  Text(AdminDashboardViewModel.formulaNote, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  if (chart != null) ...[
                    const AdminSectionTitle('Faturamento e lucro'),
                    BarChartComponent(viewModel: chart),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (most != null) RankingListComponent(viewModel: most),
                  const SizedBox(height: AppSpacing.sm),
                  if (best != null) RankingListComponent(viewModel: best),
                  const SizedBox(height: AppSpacing.md),
                  for (final s in vm.shortcuts) ...[
                    AdminMenuTileComponent(viewModel: s),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ),
            );
          },
        ),
      );
}
