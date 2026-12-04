import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import '../../app/notifications/screen_tracker.dart';
import 'notifications_view_model.dart';

class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key, required this.viewModel});

  final NotificationsViewModel viewModel;

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  NotificationsViewModel get vm => widget.viewModel;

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
  Widget build(BuildContext context) {
    return ScreenSubjectScope(
      subject: const ScreenSubject(ScreenKind.notifications),
      child: InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final c = context.colors;
            final state = vm.contentState;
            final tiles = vm.tiles;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: state != null
                  ? StateViewComponent(viewModel: state)
                  : RefreshIndicator(
                      onRefresh: vm.load,
                      child: ListView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        children: [
                          if (vm.hasUnread)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: vm.markAllRead,
                                child: const Text('Marcar todas como lidas'),
                              ),
                            ),
                          for (final tile in tiles) ...[
                            NotificationTileComponent(viewModel: tile),
                            const SizedBox(height: AppSpacing.xs),
                          ],
                          if (vm.isLoadingMore)
                            const SizedBox(
                              height: StateViewComponent.compactSize + AppSpacing.md,
                              child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
                            )
                          else if (vm.moreError != null) ...[
                            Text(vm.moreError!, style: AppTypography.body.copyWith(color: c.textSecondary)),
                            TextButton(onPressed: vm.loadMore, child: const Text('Tentar de novo')),
                          ] else if (vm.canLoadMore)
                            TextButton(onPressed: vm.loadMore, child: const Text('Ver mais')),
                        ],
                      ),
                    ),
            );
          },
        ),
      ),
    );
  }
}
