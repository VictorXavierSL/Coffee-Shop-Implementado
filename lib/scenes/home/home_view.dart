import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import '../../app/notifications/screen_tracker.dart';
import 'home_view_model.dart';

/// Monta a tela de uma aba a partir do pedido da Home (categoria do catálogo, chave da nova abertura).
typedef CatalogTabBuilder = Widget Function(String? categoryId, Key key);
typedef FavoritesTabBuilder = Widget Function(Key key);

/// Figma: "High-Fidelity (Home)". É também a moldura das abas Início, Catálogo e Favoritos: a
/// barra inferior fica **fixa** e só o conteúdo troca, com esmaecer cruzado (013 FR-002,
/// "Trocar de aba").
class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    required this.viewModel,
    required this.catalogTab,
    required this.favoritesTab,
  });

  final HomeViewModel viewModel;
  final CatalogTabBuilder catalogTab;
  final FavoritesTabBuilder favoritesTab;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  HomeViewModel get vm => widget.viewModel;
  final _barKey = GlobalKey();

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
    // Loading da primeira carga e erros de tela inteira: host das inter telas (spec 004).
    return ScreenSubjectScope(
      subject: const ScreenSubject(ScreenKind.home), // 020: na Home, só o contador muda
      child: InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final state = vm.contentState;
            final home = CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _HomeHeader(viewModel: vm, barKey: _barKey)),
                if (vm.status == HomeStatus.ready)
                  SliverPadding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        children: [
                          Expanded(child: CategoryTabsComponent(viewModel: vm.categoryTabs)),
                          // "Ver todos": catálogo já filtrado pela categoria (031 R9).
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.md),
                            child: TextButton(
                              onPressed: vm.openCatalog,
                              child: Text('Ver todos',
                                  style: AppTypography.titleSmall.copyWith(color: context.colors.primary)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Categoria: café fumegante compacto só na grade.
                if (vm.isRefreshing)
                  const SliverToBoxAdapter(
                    child: SizedBox(
                      height: StateViewComponent.compactSize + AppSpacing.md,
                      child: StateViewComponent(viewModel: StateViewFactory.loadingCompact),
                    ),
                  ),
                if (state != null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: StateViewComponent(viewModel: state),
                  )
                else
                  _ProductGrid(cards: vm.productCards),
              ],
            );
            return Scaffold(
              bottomNavigationBar: BottomNavBarComponent(viewModel: vm.bottomNav),
              body: _FadeTabs(
                selected: vm.tab,
                tabs: {
                  CoffeeTab.home: (key: null, build: () => home),
                  CoffeeTab.catalog: (
                    key: ValueKey('catalog-${vm.catalogRequest}'),
                    build: () => widget.catalogTab(vm.catalogCategoryId, ValueKey('catalog-${vm.catalogRequest}')),
                  ),
                  CoffeeTab.favorites: (
                    key: ValueKey('favorites-${vm.favoritesRequest}'),
                    build: () => widget.favoritesTab(ValueKey('favorites-${vm.favoritesRequest}')),
                  ),
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.viewModel, required this.barKey});

  final HomeViewModel viewModel;

  /// Mede a barra para a transição que a faz subir ao topo (031 R7).
  final GlobalKey barKey;

  Rect? _barRect() {
    final box = barKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final banner = viewModel.promoBanner;
    return Stack(
      children: [
        Positioned.fill(
          bottom: banner == null ? 0 : 70,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [c.heroStart, c.heroEnd],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding:
                EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, banner == null ? AppSpacing.lg : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _Location(label: viewModel.locationLabel)),
                    // 010 R1: a foto abre o perfil (tema e Sair ficam nos atalhos dele).
                    Semantics(
                      button: true,
                      label: 'Abrir meu perfil',
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: const ValueKey('home_profile_button'),
                        onTap: viewModel.openProfile,
                        child: AvatarComponent(viewModel: viewModel.avatar),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: SearchBarComponent(
                        key: barKey,
                        viewModel: viewModel.searchBar(barRect: _barRect),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    ActionButtonComponent(viewModel: viewModel.filterButton),
                  ],
                ),
                if (banner != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  PromoBannerComponent(viewModel: banner),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Location extends StatelessWidget {
  const _Location({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Localização', style: AppTypography.caption.copyWith(color: c.textSecondary)),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(color: c.onHeroMuted),
              ),
            ),
            const SizedBox(width: AppSpacing.xxs),
            Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: c.onHeroMuted),
          ],
        ),
      ],
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.cards});

  final List<ProductCardViewModel> cards;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 15,
          mainAxisSpacing: AppSpacing.lg,
          childAspectRatio: 156 / 238,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) => ProductCardComponent(viewModel: cards[i]),
          childCount: cards.length,
        ),
      ),
    );
  }
}

/// Uma aba: [key] `null` = redesenha sempre (o Início); com chave, a tela (e a ViewModel dela) é
/// criada uma vez e só refeita quando a chave muda (nova abertura do catálogo ou dos favoritos).
typedef _TabEntry = ({Key? key, Widget Function() build});

/// Abas empilhadas: cada uma é criada na primeira visita e mantida; a visível aparece por
/// esmaecer cruzado (220 ms, dentro dos 200 a 350 ms da 013). Com "reduzir movimento", troca direta.
/// As abas escondidas não recebem toques nem leitor de tela, e as animações delas param.
class _FadeTabs extends StatefulWidget {
  const _FadeTabs({required this.selected, required this.tabs});

  final CoffeeTab selected;
  final Map<CoffeeTab, _TabEntry> tabs;

  static const duration = Duration(milliseconds: 220);

  @override
  State<_FadeTabs> createState() => _FadeTabsState();
}

class _FadeTabsState extends State<_FadeTabs> {
  final _visited = <CoffeeTab>{};
  final _cache = <CoffeeTab, (Key, Widget)>{};

  Widget _child(CoffeeTab tab, _TabEntry entry) {
    final key = entry.key;
    if (key == null) return entry.build();
    final cached = _cache[tab];
    if (cached != null && cached.$1 == key) return cached.$2;
    final built = entry.build();
    _cache[tab] = (key, built);
    return built;
  }

  @override
  Widget build(BuildContext context) {
    _visited.add(widget.selected);
    final reduce = MediaQuery.of(context).disableAnimations;
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final entry in widget.tabs.entries)
          if (_visited.contains(entry.key))
            _tab(entry.key, _child(entry.key, entry.value), entry.key == widget.selected, reduce),
      ],
    );
  }

  Widget _tab(CoffeeTab tab, Widget child, bool active, bool reduce) => KeyedSubtree(
        key: ValueKey(tab),
        child: IgnorePointer(
          ignoring: !active,
          child: ExcludeSemantics(
            excluding: !active,
            // O esmaecer fica FORA do TickerMode: dentro dele, a aba que sai tinha o relógio
            // parado e ficava desenhada por cima da outra (opacidade presa em 1).
            child: AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: reduce ? Duration.zero : _FadeTabs.duration,
              curve: Curves.easeInOut,
              // 013: só a aba visível tem Hero (a mesma foto pode estar na Home e no catálogo).
              child: HeroMode(enabled: active, child: TickerMode(enabled: active, child: child)),
            ),
          ),
        ),
      );
}
