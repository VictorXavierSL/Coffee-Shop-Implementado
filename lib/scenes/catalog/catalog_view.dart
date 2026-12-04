import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'catalog_view_model.dart';

class CatalogView extends StatefulWidget {
  const CatalogView({super.key, required this.viewModel});

  final CatalogViewModel viewModel;

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  CatalogViewModel get vm => widget.viewModel;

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

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) vm.loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final state = vm.contentState;
          final c = context.colors;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: vm.status != CatalogStatus.ready
                ? (state == null ? const SizedBox.shrink() : StateViewComponent(viewModel: state))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CategoryTabsComponent(viewModel: vm.categoryTabs),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
                        child: Text(vm.totalLabel, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                      ),
                      if (vm.isRefreshing)
                        const SizedBox(
                          height: StateViewComponent.compactSize + AppSpacing.md,
                          child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
                        ),
                      Expanded(
                        child: state != null
                            ? StateViewComponent(viewModel: state)
                            : NotificationListener<ScrollNotification>(
                                onNotification: _onScroll,
                                child: ListView(
                                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
                                  children: [
                                    for (final tile in vm.tiles)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                        child: ProductListTileComponent(viewModel: tile),
                                      ),
                                    if (vm.isLoadingMore)
                                      const SizedBox(
                                        height: StateViewComponent.compactSize + AppSpacing.md,
                                        child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
                                      ),
                                  ],
                                ),
                              ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
