import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'search_view_model.dart';

/// Tela de busca (031, prévia 04): barra no topo, histórico e mais pedidos com o campo vazio,
/// resultados com `ProductListTile`.
class SearchView extends StatefulWidget {
  const SearchView({super.key, required this.viewModel});

  final SearchViewModel viewModel;

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  SearchViewModel get vm => widget.viewModel;
  final _focus = FocusNode();
  Animation<double>? _routeAnimation;

  @override
  void initState() {
    super.initState();
    vm.start();
    // Marco `keyboard` (380 ms): o campo recebe o foco quando a barra chega ao topo.
    WidgetsBinding.instance.addPostFrameCallback((_) => _watchRoute());
  }

  /// 009 T014: a primeira montagem da rota é fora da tela (medida dos Heroes), e lá a animação já
  /// parece concluída; ler nesse momento dava o foco no início da subida. Por isso a decisão
  /// espera o quadro em que a rota está na tela.
  void _watchRoute() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route?.offstage ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _watchRoute());
      return;
    }
    final animation = route?.animation;
    _routeAnimation = animation;
    if (animation == null || animation.isCompleted) {
      _focusField();
    } else {
      animation.addStatusListener(_onRouteStatus);
    }
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _routeAnimation?.removeStatusListener(_onRouteStatus);
      _focusField();
    }
  }

  void _focusField() {
    if (mounted) _focus.requestFocus();
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _focus.dispose();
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
          final empty = vm.emptyState;
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: SearchBarComponent(
                            key: ValueKey(vm.fieldVersion),
                            viewModel: vm.searchBar,
                            focusNode: _focus,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        ActionButtonComponent(viewModel: vm.bagButton),
                      ],
                    ),
                  ),
                  if (vm.isLoading)
                    const SizedBox(
                      height: StateViewComponent.compactSize + AppSpacing.md,
                      child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
                    ),
                  Expanded(
                    child: empty != null
                        ? StateViewComponent(viewModel: empty)
                        : NotificationListener<ScrollNotification>(
                            onNotification: _onScroll,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
                              children: vm.isSearching ? _results() : _idle(context),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _results() => [
        for (final tile in vm.resultTiles)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ProductListTileComponent(viewModel: tile),
          ),
        if (vm.isLoadingMore)
          const SizedBox(
            height: StateViewComponent.compactSize + AppSpacing.md,
            child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
          ),
      ];

  List<Widget> _idle(BuildContext context) => [
        SearchHistoryListComponent(viewModel: vm.historyList),
        if (vm.popularTiles.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text('Mais pedidos', style: AppTypography.title.copyWith(color: context.colors.textPrimary)),
          const SizedBox(height: AppSpacing.sm),
          for (final tile in vm.popularTiles)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ProductListTileComponent(viewModel: tile),
            ),
        ],
      ];
}
