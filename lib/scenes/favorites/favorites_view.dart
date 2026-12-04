import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'favorites_view_model.dart';

/// Favoritos (prévia 04): lista de linhas com foto, nome, "sub · preço" e coração.
class FavoritesView extends StatefulWidget {
  const FavoritesView({super.key, required this.viewModel});

  final FavoritesViewModel viewModel;

  @override
  State<FavoritesView> createState() => _FavoritesViewState();
}

class _FavoritesViewState extends State<FavoritesView> {
  FavoritesViewModel get vm => widget.viewModel;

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
          final state = vm.contentState;
          final tiles = vm.tiles;
          return Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: state != null
                ? StateViewComponent(viewModel: state)
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: tiles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, i) => ProductListTileComponent(viewModel: tiles[i]),
                  ),
          );
        },
      ),
    );
  }
}
