import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../catalog_scaffold.dart';

/// Telas de estado e animações (spec 003): todas as variantes, "Repetir", simular sucesso ou
/// falha da recuperação, simular a volta da rede e o resultado do pagamento em tela inteira.
class StateScreensPage extends StatefulWidget {
  const StateScreensPage({super.key});

  @override
  State<StateScreensPage> createState() => _StateScreensPageState();
}

class _StateScreensPageState extends State<StateScreensPage> {
  int _token = 0;
  bool _retrySucceeds = true;
  bool _networkBack = false;

  void _replay() => setState(() {
        _token++;
        _networkBack = false;
      });

  Future<bool> _fakeRetry() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _retrySucceeds;
  }

  void _recovered(String what) {
    AppMessageComponent.show(context, AppMessageFactory.success('$what: a cena trocaria o conteúdo agora.'));
  }

  void _openPayment(PaymentResultViewModel Function(ValueChanged<String>) make) {
    Navigator.of(context).push(PageRouteBuilder<void>(
      pageBuilder: (routeContext, _, __) => PaymentResultComponent(
        viewModel: make((destination) {
          Navigator.of(routeContext).pop();
          AppMessageComponent.show(context, AppMessageFactory.info('Destino: $destination'));
        }),
      ),
      transitionDuration: Duration.zero,
    ));
  }

  ShowcaseItem _screen(String caption, StateViewViewModel vm) => ShowcaseItem(
        caption: caption,
        child: SizedBox(height: 440, child: StateViewComponent(viewModel: vm, playToken: _token)),
      );

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Telas de estado',
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ActionButtonComponent(viewModel: ActionButtonFactory.primary(label: '↺ Repetir', onPressed: _replay, expand: false)),
            FilterChip(
              label: Text(_retrySucceeds ? 'Recuperação: dá certo' : 'Recuperação: falha'),
              selected: _retrySucceeds,
              onSelected: (v) => setState(() => _retrySucceeds = v),
            ),
            ActionButtonComponent(
              viewModel: ActionButtonFactory.outline(
                label: 'Simular volta da rede',
                onPressed: () => setState(() => _networkBack = true),
              ),
            ),
            ActionButtonComponent(
              viewModel: ActionButtonFactory.outline(
                label: 'Café passando',
                onPressed: () => CoffeePassTransition.play(context, CoffeePassFactory.recovery(onCovered: () {})),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Loading (café fumegante)',
          description: 'Entrada/login em tela cheia e a versão compacta do loading parcial (004).',
          items: [
            ShowcaseItem(caption: 'Tela cheia', child: SizedBox(height: 240, child: StateViewComponent(viewModel: StateViewFactory.loading, playToken: _token))),
            ShowcaseItem(caption: 'Compacto', child: SizedBox(height: 100, child: StateViewComponent(viewModel: StateViewFactory.loadingCompact, playToken: _token))),
          ],
        ),
        ShowcaseSection(
          title: 'Erro, fora do ar e sem internet',
          wrap: false,
          items: [
            _screen('Algo deu errado (coffee_spilled)', StateViewFactory.error(
              message: 'Não foi possível carregar o cardápio.',
              onAnimatedRetry: _fakeRetry,
              onRecovered: () => _recovered('Erro'),
            )),
            _screen('Fora do ar (server_down)', StateViewFactory.serverDown(
              onAnimatedRetry: _fakeRetry,
              onRecovered: () => _recovered('Fora do ar'),
            )),
            _screen('Sem internet (no_internet)', StateViewFactory.noInternet(
              onRetry: () {},
              networkRestored: _networkBack,
              onRecovered: () => _recovered('Rede'),
            )),
          ],
        ),
        ShowcaseSection(
          title: 'Não encontrado e indisponível (cup_empty)',
          wrap: false,
          items: [
            _screen('Não encontrado', StateViewFactory.notFound(message: 'Esse café saiu do cardápio.', onAction: () {})),
            _screen('Indisponível', StateViewFactory.unavailable(
              title: 'Iced Latte indisponível no momento',
              message: 'Volte ao cardápio para escolher outro café.',
              onAnimatedAction: () async => true,
              onRecovered: () => _recovered('Voltar ao cardápio'),
            )),
          ],
        ),
        ShowcaseSection(
          title: 'Resultado do pagamento (tela inteira)',
          description: 'Não avança sozinho. Os botões só aparecem com a tela coberta.',
          items: [
            ShowcaseItem(
              caption: 'Aprovado',
              child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(
                label: 'Abrir', expand: false, onPressed: () => _openPayment((exit) => PaymentResultFactory.approved(onExitTo: exit)))),
            ),
            ShowcaseItem(
              caption: 'Recusado',
              child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(
                label: 'Abrir', expand: false, onPressed: () => _openPayment((exit) => PaymentResultFactory.declined(onExitTo: exit)))),
            ),
            ShowcaseItem(
              caption: 'Estornado',
              child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(
                label: 'Abrir', expand: false, onPressed: () => _openPayment((exit) => PaymentResultFactory.refunded(onExitTo: exit)))),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Todas as animações (pelo id do registro)',
          items: [
            for (final id in StateAnimationId.values.where((id) => !id.isNavigation))
              ShowcaseItem(
                caption: '${id.key} · ${id.timeline.durationMs} ms',
                child: StateAnimationView(id: id, dimension: 140, playToken: _token),
              ),
          ],
        ),
      ],
    );
  }
}
