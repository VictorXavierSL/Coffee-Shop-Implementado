import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'order_chat_view_model.dart';

class OrderChatView extends StatefulWidget {
  const OrderChatView({super.key, required this.viewModel});
  final OrderChatViewModel viewModel;

  @override
  State<OrderChatView> createState() => _OrderChatViewState();
}

class _OrderChatViewState extends State<OrderChatView> {
  OrderChatViewModel get vm => widget.viewModel;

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
            final quick = vm.quickReplies;
            return Scaffold(
              appBar: TopBarComponent(viewModel: vm.topBar),
              body: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(children: [
                      Expanded(
                        child: bubbles.isEmpty
                            ? Center(
                                child: Text(OrderChatViewModel.emptyText,
                                    style: AppTypography.body.copyWith(color: c.textSecondary)))
                            : ListView(
                                reverse: true,
                                padding: const EdgeInsets.all(AppSpacing.md),
                                children: [for (final b in bubbles.reversed) ChatBubbleComponent(viewModel: b)],
                              ),
                      ),
                      if (quick != null) QuickRepliesComponent(viewModel: quick),
                      ChatComposerComponent(viewModel: vm.composer),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      );
}
