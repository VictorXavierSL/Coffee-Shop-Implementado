import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_chat_detail_view_model.dart';

class AdminChatDetailView extends StatefulWidget {
  const AdminChatDetailView({super.key, required this.viewModel});
  final AdminChatDetailViewModel viewModel;

  @override
  State<AdminChatDetailView> createState() => _AdminChatDetailViewState();
}

class _AdminChatDetailViewState extends State<AdminChatDetailView> {
  AdminChatDetailViewModel get vm => widget.viewModel;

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
            final bubbles = vm.bubbles;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: AdminPage(
                children: [
                  Text(AdminChatDetailViewModel.readOnly, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.sm),
                  if (vm.thread != null && bubbles.isEmpty)
                    Text(AdminChatDetailViewModel.emptyText, style: AppTypography.body.copyWith(color: c.textSecondary)),
                  for (final b in bubbles) ChatBubbleComponent(viewModel: b),
                ],
              ),
            );
          },
        ),
      );
}
