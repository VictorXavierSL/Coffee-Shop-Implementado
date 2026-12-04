import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'my_cards_view_model.dart';

class MyCardsView extends StatefulWidget {
  const MyCardsView({super.key, required this.viewModel});

  final MyCardsViewModel viewModel;

  @override
  State<MyCardsView> createState() => _MyCardsViewState();
}

class _MyCardsViewState extends State<MyCardsView> {
  MyCardsViewModel get vm => widget.viewModel;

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
    return InterScreenHost(
      controller: vm,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final c = context.colors;
          final state = vm.contentState;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: state != null
                ? StateViewComponent(viewModel: state)
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      for (final tile in vm.tiles) ...[
                        SavedCardTileComponent(viewModel: tile),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      ActionButtonComponent(viewModel: vm.addButton),
                      const SizedBox(height: AppSpacing.sm),
                      Text(MyCardsViewModel.footer, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
