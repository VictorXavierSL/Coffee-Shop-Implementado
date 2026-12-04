import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../catalog_scaffold.dart';

void _noop() {}

// ============================================================ Action Button

class ActionButtonPage extends StatelessWidget {
  const ActionButtonPage({super.key});

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Action Button',
      children: [
        ShowcaseSection(
          title: 'Primary',
          description: 'Ação principal da tela: "Começar", "Comprar agora", "Fazer pedido".',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Habilitado', child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(label: 'Comprar agora', onPressed: _noop))),
            ShowcaseItem(caption: 'Carregando', child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(label: 'Comprar agora', isLoading: true, onPressed: _noop))),
            ShowcaseItem(caption: 'Desabilitado', child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(label: 'Indisponível', isEnabled: false))),
          ],
        ),
        ShowcaseSection(
          title: 'Secondary',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Habilitado', child: ActionButtonComponent(viewModel: ActionButtonFactory.secondary(label: 'Atualizar status', onPressed: _noop))),
          ],
        ),
        ShowcaseSection(
          title: 'Outline',
          description: 'Pílula pequena com ícone ("Edit Address", "Add Note").',
          items: [
            ShowcaseItem(caption: 'Com ícone', child: ActionButtonComponent(viewModel: ActionButtonFactory.outline(label: 'Editar endereço', icon: Icons.edit_outlined, onPressed: _noop))),
            ShowcaseItem(caption: 'Só texto', child: ActionButtonComponent(viewModel: ActionButtonFactory.outline(label: 'Adicionar nota', onPressed: _noop))),
          ],
        ),
        ShowcaseSection(
          title: 'Ícone',
          description: 'O botão de adicionar item ("+") é um botão de ícone primary pequeno.',
          items: [
            ShowcaseItem(caption: 'Adicionar (+)', child: ActionButtonComponent(viewModel: ActionButtonFactory.addItem(onPressed: _noop))),
            ShowcaseItem(caption: '+ desabilitado', child: ActionButtonComponent(viewModel: ActionButtonFactory.addItem(isEnabled: false))),
            ShowcaseItem(caption: 'Filtro', child: ActionButtonComponent(viewModel: ActionButtonFactory.filter(onPressed: _noop))),
            ShowcaseItem(caption: 'Voltar', child: ActionButtonComponent(viewModel: ActionButtonFactory.back(onPressed: _noop))),
            ShowcaseItem(caption: 'Favorito', child: ActionButtonComponent(viewModel: ActionButtonFactory.favorite(isFavorite: true, onPressed: _noop))),
            ShowcaseItem(
              caption: 'Hero (sobre fundo escuro)',
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                color: context.colors.heroStart,
                child: ActionButtonComponent(
                  viewModel: ActionButtonFactory.heroIcon(icon: Icons.logout_rounded, semanticLabel: 'Sair', onPressed: _noop),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================== Text Field

class TextFieldPage extends StatelessWidget {
  const TextFieldPage({super.key});

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Text Field',
      children: [
        ShowcaseSection(
          title: 'Formulário',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'E-mail', child: AppTextFieldComponent(viewModel: AppTextFieldFactory.email())),
            ShowcaseItem(caption: 'Senha (com mostrar/ocultar)', child: AppTextFieldComponent(viewModel: AppTextFieldFactory.password())),
            ShowcaseItem(caption: 'Erro de validação', child: AppTextFieldComponent(viewModel: AppTextFieldFactory.email(initialValue: 'ana@', errorText: 'E-mail inválido.'))),
            ShowcaseItem(caption: 'Desabilitado', child: AppTextFieldComponent(viewModel: AppTextFieldFactory.email(initialValue: 'ana@coffee.dev', isEnabled: false))),
          ],
        ),
        ShowcaseSection(
          title: 'Busca',
          description: 'Variante escura usada no cabeçalho da Home.',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Search',
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.colors.heroStart,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: AppTextFieldComponent(viewModel: AppTextFieldFactory.search()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// =============================================================== Selection

class SelectionPage extends StatefulWidget {
  const SelectionPage({super.key});

  @override
  State<SelectionPage> createState() => _SelectionPageState();
}

class _SelectionPageState extends State<SelectionPage> {
  String _size = 'M';
  int _category = 0;
  bool _delivery = true;

  @override
  Widget build(BuildContext context) {
    const categories = ['Todos', 'Machiato', 'Latte', 'Americano'];
    return CatalogScaffold(
      title: 'Selection',
      children: [
        ShowcaseSection(
          title: 'Chip de tamanho (interativo)',
          items: [
            for (final s in const ['S', 'M', 'L'])
              ShowcaseItem(
                caption: s == _size ? 'Selecionado' : 'Normal',
                child: SelectableChipComponent(
                  viewModel: SelectableChipFactory.size(
                    label: s,
                    isSelected: s == _size,
                    onSelected: () => setState(() => _size = s),
                  ),
                ),
              ),
          ],
        ),
        ShowcaseSection(
          title: 'Chip de categoria (interativo)',
          items: [
            for (var i = 0; i < categories.length; i++)
              ShowcaseItem(
                caption: i == _category ? 'Ativo' : 'Inativo',
                child: SelectableChipComponent(
                  viewModel: SelectableChipFactory.category(
                    label: categories[i],
                    isSelected: i == _category,
                    onSelected: () => setState(() => _category = i),
                  ),
                ),
              ),
            ShowcaseItem(
              caption: 'Desabilitado',
              child: SelectableChipComponent(
                viewModel: SelectableChipFactory.category(label: 'Mocha', isSelected: false, isEnabled: false),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Segmented control',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: _delivery ? 'Entregar' : 'Retirar',
              child: SegmentedControlComponent(
                viewModel: SegmentedControlFactory.deliveryType(
                  isDelivery: _delivery,
                  onChanged: (i) => setState(() => _delivery = i == 0),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================== Navigation

class NavigationPage extends StatefulWidget {
  const NavigationPage({super.key});

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  int _category = 0;
  CoffeeTab _tab = CoffeeTab.home;

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Navigation',
      children: [
        ShowcaseSection(
          title: 'Top bar',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Voltar + título', child: TopBarComponent(viewModel: TopBarFactory.back(title: 'Pedido', onBack: _noop))),
            ShowcaseItem(caption: 'Detalhe com favorito', child: TopBarComponent(viewModel: TopBarFactory.detail(title: 'Detalhes', isFavorite: false, onBack: _noop, onFavorite: _noop))),
          ],
        ),
        ShowcaseSection(
          title: 'Category tabs',
          description: 'Componente composto por Selectable Chips.',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Rolagem horizontal',
              child: CategoryTabsComponent(
                padding: EdgeInsets.zero,
                viewModel: CategoryTabsFactory.make(
                  labels: const ['Todos', 'Machiato', 'Latte', 'Americano', 'Mocha'],
                  selectedIndex: _category,
                  onSelected: (i) => setState(() => _category = i),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Bottom nav bar',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Aba ativa com "dot"; sacola com contador',
              child: BottomNavBarComponent(
                viewModel: BottomNavBarFactory.coffeeShop(
                  selected: _tab,
                  bagCount: 2,
                  onSelected: (t) => setState(() => _tab = t),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ================================================================= Product

class ProductPage extends StatelessWidget {
  const ProductPage({super.key});

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Product',
      children: [
        ShowcaseSection(
          title: 'Product card',
          description: '156×238 no Figma. A foto usa placeholder até as imagens serem exportadas.',
          items: [
            ShowcaseItem(
              caption: 'Disponível',
              child: SizedBox(
                width: 156,
                height: 238,
                child: ProductCardComponent(
                  viewModel: ProductCardFactory.make(
                    title: 'Caffe Mocha',
                    subtitle: 'Deep Foam',
                    priceLabel: r'$ 4.53',
                    rating: 4.8,
                    onTap: _noop,
                    onAdd: _noop,
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Indisponível',
              child: SizedBox(
                width: 156,
                height: 238,
                child: ProductCardComponent(
                  viewModel: ProductCardFactory.unavailable(
                    title: 'Iced Latte',
                    subtitle: 'Indisponível',
                    priceLabel: r'$ 4.10',
                    rating: 4.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Promo banner',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Promoção', child: PromoBannerComponent(viewModel: PromoBannerFactory.make(title: 'Leve 2, pague 1'))),
          ],
        ),
        ShowcaseSection(
          title: 'Feature badge e Rating',
          items: [
            const ShowcaseItem(caption: 'Entrega rápida', child: FeatureBadgeComponent(viewModel: FeatureBadgeFactory.fastDelivery)),
            const ShowcaseItem(caption: 'Grão selecionado', child: FeatureBadgeComponent(viewModel: FeatureBadgeFactory.qualityBean)),
            const ShowcaseItem(caption: 'Leite extra', child: FeatureBadgeComponent(viewModel: FeatureBadgeFactory.extraMilk)),
            const ShowcaseItem(caption: 'Rating inline', child: RatingLabel.inline(rating: 4.8, reviewCount: 230)),
            ShowcaseItem(
              caption: 'Rating badge',
              child: Container(
                width: 80,
                height: 40,
                alignment: Alignment.topRight,
                decoration: BoxDecoration(
                  color: context.colors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const RatingLabel.badge(rating: 4.8),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Grão e escala sensorial (006)',
          description: 'Card "GRÃO" com o saco do BeanBagRegistry; índice sem valor não vira linha.',
          items: [
            for (final key in BeanBagRegistry.keys)
              ShowcaseItem(
                caption: key,
                child: SizedBox(
                  width: 300,
                  child: BeanCardComponent(
                    viewModel: BeanCardFactory.make(name: 'Bourbon Amarelo', origin: 'MG', roast: 'torra média', artKey: key),
                  ),
                ),
              ),
            ShowcaseItem(
              caption: 'Escala (cheio, meio, vazio)',
              child: SizedBox(
                width: 300,
                child: Column(
                  children: [
                    BeanScaleComponent(viewModel: BeanScaleFactory.index(label: 'Acidez', value: 3.5)),
                    BeanScaleComponent(viewModel: BeanScaleFactory.index(label: 'Doçura', value: 4)),
                    BeanScaleComponent(viewModel: BeanScaleFactory.index(label: 'Corpo', value: 0.5)),
                  ],
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Tamanho com volume',
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                SelectableChipComponent(viewModel: SelectableChipFactory.size(label: 'P', caption: '150 ml', isSelected: false, onSelected: _noop)),
                const SizedBox(width: 8),
                SelectableChipComponent(viewModel: SelectableChipFactory.size(label: 'M', caption: '250 ml', isSelected: true, onSelected: _noop)),
              ]),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Avaliações (006)',
          items: [
            ShowcaseItem(caption: 'Resumo', child: RatingSummaryComponent(viewModel: RatingSummaryFactory.make(average: 4.8, count: 4))),
            ShowcaseItem(caption: 'Sem avaliações', child: RatingSummaryComponent(viewModel: RatingSummaryFactory.empty())),
            ShowcaseItem(
              caption: 'Avaliação (texto literal)',
              child: SizedBox(
                width: 300,
                child: ReviewTileComponent(
                  viewModel: ReviewTileFactory.make(
                    authorName: 'Carla M.',
                    rating: 4,
                    dateLabel: '12/11/2026',
                    comment: 'Cremoso e equilibrado. <script>alert(1)</script>',
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Com o selo (019)',
              child: SizedBox(
                width: 300,
                child: ReviewTileComponent(
                  viewModel: ReviewTileFactory.make(
                      authorName: 'Ana S.', rating: 5, dateLabel: '03/12/2026', comment: 'Chegou quentinho.', verifiedPurchase: true),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Formulário de avaliação (019)',
              child: SizedBox(
                width: 320,
                child: RatingFormComponent(
                  viewModel: RatingFormFactory.make(
                    title: 'Caffe Mocha',
                    subtitle: 'Café 1 de 2',
                    rating: 4,
                    comment: 'Cremoso ☕',
                    onRatingChanged: (_) {},
                    onCommentChanged: (_) {},
                    onSubmit: () {},
                  ),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Notificações (020)',
          items: [
            ShowcaseItem(
              caption: 'Não lida',
              child: SizedBox(
                width: 320,
                child: NotificationTileComponent(
                  viewModel: NotificationTileFactory.make(
                      type: 'out_for_delivery',
                      title: 'Seu pedido saiu para entrega',
                      body: 'Pedido 1001: acompanhe o entregador no mapa.',
                      timeLabel: 'há 5 min',
                      unread: true,
                      onTap: () {}),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Lida',
              child: SizedBox(
                width: 320,
                child: NotificationTileComponent(
                  viewModel: NotificationTileFactory.make(
                      type: 'invoice_issued',
                      title: 'Nota fiscal disponível (demonstração)',
                      body: 'Pedido 1001: baixe o PDF ou o XML no detalhamento.',
                      timeLabel: 'ontem',
                      onTap: () {}),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Aviso curto no topo, com "+2"',
              child: SizedBox(
                width: 340,
                child: NotificationBannerComponent(
                  viewModel: NotificationBannerFactory.make(
                      type: 'pix_expiring',
                      title: 'Seu Pix expira em 2 minutos',
                      body: 'Pedido 1001: pague antes que o código vença.',
                      extraCount: 2,
                      onTap: () {},
                      onDismiss: () {}),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Contador "9+" na aba',
              child: SizedBox(
                width: 340,
                child: BottomNavBarComponent(
                  viewModel: BottomNavBarFactory.coffeeShop(selected: CoffeeTab.home, bagCount: 2, notificationCount: 12),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Linha de produto (006 e 031)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Favoritos (coração)',
              child: ProductListTileComponent(
                viewModel: ProductListTileFactory.make(
                  title: 'Caffe Mocha',
                  subtitle: 'Deep Foam',
                  priceLabel: r'a partir de R$ 4,53',
                  rating: 4.8,
                  isFavorite: true,
                  onTap: _noop,
                  onFavorite: _noop,
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Busca e catálogo ("+")',
              child: ProductListTileComponent(
                viewModel: ProductListTileFactory.make(
                  title: 'Flat White',
                  subtitle: 'Espresso',
                  priceLabel: r'a partir de R$ 3,53',
                  rating: 4.3,
                  onTap: _noop,
                  onAdd: _noop,
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Indisponível',
              child: ProductListTileComponent(
                viewModel: ProductListTileFactory.unavailable(title: 'Iced Latte', subtitle: 'Gelado'),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Indicação do dia (006)',
          items: [
            ShowcaseItem(
              caption: 'Popup',
              child: Builder(
                builder: (context) => ActionButtonComponent(
                  viewModel: ActionButtonFactory.primary(
                    label: 'Abrir',
                    expand: false,
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => RecommendationDialogComponent(
                        viewModel: RecommendationDialogFactory.make(
                          productName: 'Panna',
                          basedOn: 'Americano',
                          relation: 'category',
                          onView: () => Navigator.pop(ctx),
                          onDismiss: () => Navigator.pop(ctx),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Busca (031)',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Barra da Home (abre a busca)', child: SearchBarComponent(viewModel: SearchBarFactory.homeTrigger(onTap: _noop))),
            ShowcaseItem(
              caption: 'Barra ativa (voltar, "×", 50 caracteres)',
              child: SearchBarComponent(
                viewModel: SearchBarFactory.active(initialValue: 'mocha', autofocus: false, onBack: _noop),
              ),
            ),
            ShowcaseItem(
              caption: 'Buscas recentes',
              child: SearchHistoryListComponent(
                viewModel: SearchHistoryListFactory.recent(
                  entries: const ['mocha', 'latte', '<script>alert(1)</script>'],
                  onSelected: (_) {},
                  onClear: _noop,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ================================================================ Checkout

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  int _quantity = 1;
  bool _couponSaved = false;
  int _extra = 0;
  int _method = 0;

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Checkout',
      children: [
        ShowcaseSection(
          title: 'Cart item tile (interativo)',
          description: 'Composição: o tile contém um Quantity Stepper.',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Quantidade $_quantity',
              child: CartItemTileComponent(
                viewModel: CartItemTileFactory.make(
                  title: 'Caffe Mocha',
                  subtitle: 'Deep Foam · M',
                  quantity: _quantity,
                  onIncrement: () => setState(() => _quantity++),
                  onDecrement: () => setState(() => _quantity--),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Card preview (011-A)',
          description: 'Cartão que toma forma enquanto se digita; cores por bandeira, iguais nos dois temas; sem o código de segurança.',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Vazio',
              child: CardPreviewComponent(
                viewModel: CardPreviewFactory.make(brand: 'other', brandLabel: 'Cartão', digits: '', holder: '', expiry: ''),
              ),
            ),
            ShowcaseItem(
              caption: 'Visa digitando',
              child: CardPreviewComponent(
                viewModel: CardPreviewFactory.make(brand: 'visa', brandLabel: 'Visa', digits: '424242', holder: 'Ana Souza', expiry: '12/3'),
              ),
            ),
            ShowcaseItem(
              caption: 'Elo completo',
              child: CardPreviewComponent(
                viewModel: CardPreviewFactory.make(brand: 'elo', brandLabel: 'Elo', digits: '6362970000457013', holder: 'Caio Lima', expiry: '08/29'),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Promoções e cupons (022-A)',
          description: 'Card de promoção (destaque do banner e comum) e a folha "Adicionar cupom" com "Seus cupons".',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Destaque (banner)',
              child: PromotionCardComponent(
                viewModel: PromotionCardFactory.make(
                  tag: 'Promo',
                  title: 'Leve 2, pague 1',
                  rule: '50% no Caffe Mocha e no Flat White com o cupom LEVE2',
                  endsAt: DateTime.utc(2027, 12, 31, 12),
                  couponCode: 'LEVE2',
                  isSaved: _couponSaved,
                  hasProducts: true,
                  isHighlighted: true,
                  onSave: () => setState(() => _couponSaved = true),
                  onSeeProducts: () {},
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Comum, já salvo',
              child: PromotionCardComponent(
                viewModel: PromotionCardFactory.make(
                  tag: 'Cupom',
                  title: '10% para o seu café',
                  rule: r'10% nos produtos em pedidos a partir de R$ 20,00',
                  endsAt: DateTime.utc(2027, 12, 31, 12),
                  couponCode: 'CAFE10',
                  isSaved: true,
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Folha "Adicionar cupom"',
              child: CouponSheetComponent(
                viewModel: CouponSheetFactory.make(
                  now: DateTime.utc(2026, 12, 3, 15),
                  coupons: [
                    (code: 'BEMVINDO10', rule: '10% no primeiro pedido', expiresAt: DateTime.utc(2026, 12, 4, 2)),
                    (code: 'LEVE2', rule: '50% no Caffe Mocha e no Flat White', expiresAt: DateTime.utc(2027, 12, 31, 12)),
                  ],
                  code: 'cafe1',
                  errorText: 'Cupom não encontrado.',
                  appliedCode: 'LEVE2',
                  onCodeChanged: (_) {},
                  onApply: () {},
                  onUse: (_) {},
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Personalização (023)',
          description: 'Item com resumo e "Editar"; adicional com limite ("Máximo 2" e o "+" desativado) e esgotado.',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Cart item tile com resumo',
              child: CartItemTileComponent(
                viewModel: CartItemTileFactory.make(
                  title: 'Caffe Mocha',
                  subtitle: r'M · R$ 22,90',
                  quantity: 1,
                  customizationSummary: 'Aveia · Pouco açúcar · +2 doses · Obs.: bem quente',
                  onEdit: _noop,
                  onIncrement: _noop,
                  onDecrement: _noop,
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Extra stepper row ($_extra de 2)',
              child: ExtraStepperRowComponent(
                viewModel: ExtraStepperRowFactory.make(
                  name: 'Dose extra de espresso',
                  priceLabel: r'+ R$ 3,00',
                  quantity: _extra,
                  max: 2,
                  onIncrement: () => setState(() => _extra++),
                  onDecrement: () => setState(() => _extra--),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Esgotado',
              child: ExtraStepperRowComponent(
                viewModel: ExtraStepperRowFactory.make(
                  name: 'Chantilly',
                  priceLabel: r'+ R$ 2,50',
                  quantity: 0,
                  max: 1,
                  isAvailable: false,
                  onIncrement: _noop,
                  onDecrement: _noop,
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Action tile',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Desconto (com borda)', child: ActionTileComponent(viewModel: ActionTileFactory.discount(text: '1 desconto aplicado', onTap: _noop))),
            ShowcaseItem(caption: 'Forma de pagamento', child: ActionTileComponent(viewModel: ActionTileFactory.paymentMethod(method: 'Dinheiro/Carteira', amountLabel: r'$ 5.53', onTap: _noop))),
          ],
        ),
        ShowcaseSection(
          title: 'Payment method tile (007)',
          description: 'Pix, crédito ou débito; com cartão, o cartão salvo mascarado.',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Formas',
              child: Column(children: [
                for (final (i, vm) in [
                  PaymentMethodTileFactory.pix(isSelected: _method == 0, onTap: () => setState(() => _method = 0)),
                  PaymentMethodTileFactory.credit(isSelected: _method == 1, onTap: () => setState(() => _method = 1)),
                  PaymentMethodTileFactory.debit(isSelected: _method == 2, onTap: () => setState(() => _method = 2)),
                ].indexed) ...[
                  if (i > 0) const SizedBox(height: 8),
                  PaymentMethodTileComponent(viewModel: vm),
                ],
              ]),
            ),
            ShowcaseItem(
              caption: 'Cartão salvo',
              child: PaymentMethodTileComponent(
                viewModel: PaymentMethodTileFactory.savedCard(
                    label: 'Visa •••• 4242', holderAndExpiry: 'ANA SOUZA · 12/30', isSelected: true, onTap: _noop),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Detalhamento do pedido (016)',
          items: [
            ShowcaseItem(
              caption: 'Barras (entrega, etapa 3)',
              child: SizedBox(
                width: 300,
                child: ProgressStepsComponent(
                  viewModel: ProgressStepsFactory.make(
                    labels: const ['Pedido confirmado', 'Preparação', 'Aguardando entregador', 'Saiu para entrega', 'Estamos na porta'],
                    current: 2,
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Item do pedido',
              child: SizedBox(
                width: 300,
                child: OrderItemTileComponent(
                  viewModel: OrderItemTileFactory.make(
                    name: 'Caffe Mocha', size: 'M', sizeMl: 250, quantity: 2, lineTotal: 29.8, customization: 'Leite de aveia · +1 shot'),
                ),
              ),
            ),
            const ShowcaseItem(
              caption: 'Na porta (delivery_at_door)',
              child: StateAnimationView(id: StateAnimationId.deliveryAtDoor, dimension: 200),
            ),
            ShowcaseItem(
              caption: 'Pedido cancelado (017)',
              child: SizedBox(
                width: 300,
                height: 480,
                child: OrderCancelledComponent(
                  viewModel: OrderCancelledFactory.make(onViewOrder: () {}, onBackToMenu: () {}),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Mapa da entrega (008)',
          items: [
            ShowcaseItem(
              caption: 'Mapa simplificado (plano B)',
              child: SizedBox(
                width: 300,
                height: 200,
                child: SimpleMapComponent(
                  viewModel: SimpleMapFactory.delivery(
                    store: (lat: -10.1845, lng: -48.3336),
                    destination: (lat: -10.1789, lng: -48.3276),
                    route: const [(lat: -10.1845, lng: -48.3336), (lat: -10.1789, lng: -48.3336), (lat: -10.1789, lng: -48.3276)],
                    courier: (lat: -10.1800, lng: -48.3336),
                    onRetry: _noop,
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Retirada',
              child: SizedBox(
                width: 300,
                height: 200,
                child: SimpleMapComponent(viewModel: SimpleMapFactory.pickUp(store: (lat: -10.1845, lng: -48.3336), showNotice: false)),
              ),
            ),
            ShowcaseItem(
              caption: 'Resumo',
              child: SizedBox(
                width: 300,
                child: MapSummaryComponent(
                  viewModel: MapSummaryFactory.make(stage: 'Saiu para entrega', distanceMeters: 3200, etaMinutes: 12, courierName: 'Carlos Lima'),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Pix QR code (015)',
          description: 'Matriz pronta do servidor, preto no branco nos dois temas, com margem; esmaecido quando não vale mais.',
          items: [
            ShowcaseItem(
              caption: 'Aguardando',
              child: PixQrCodeComponent(viewModel: PixQrCodeFactory.awaiting(rows: _sampleQrRows, size: 160)),
            ),
            ShowcaseItem(
              caption: 'Expirado',
              child: PixQrCodeComponent(viewModel: PixQrCodeFactory.inactive(rows: _sampleQrRows, size: 160)),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Cart panel (007)',
          description: 'Painel lateral da sacola: linhas, subtotal e "Ver carrinho completo".',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Com itens · badge da sacola',
              child: Column(children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: ActionButtonComponent(viewModel: ActionButtonFactory.bag(count: _quantity, onPressed: _noop)),
                ),
                SizedBox(
                  height: 360,
                  child: CartPanelComponent(
                    viewModel: CartPanelFactory.make(
                      count: _quantity,
                      lines: [
                        CartItemTileFactory.make(
                          title: 'Caffe Mocha',
                          subtitle: 'M · R\$ 14,90',
                          quantity: _quantity,
                          onIncrement: () => setState(() => _quantity++),
                          onDecrement: () => setState(() => _quantity = _quantity > 0 ? _quantity - 1 : 0),
                        ),
                      ],
                      subtotalLabel: 'R\$ ${(_quantity * 14.9).toStringAsFixed(2).replaceAll('.', ',')}',
                      onOpenCart: _noop,
                      onClose: _noop,
                    ),
                  ),
                ),
              ]),
            ),
            ShowcaseItem(
              caption: 'Vazio',
              child: SizedBox(
                height: 300,
                child: CartPanelComponent(
                  viewModel: CartPanelFactory.make(
                      count: 0, lines: const [], subtotalLabel: 'R\$ 0,00', onOpenCart: _noop, onClose: _noop),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Summary row',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Linha simples', child: SummaryRowComponent(viewModel: SummaryRowFactory.line(label: 'Preço', value: r'$ 4.53'))),
            ShowcaseItem(caption: 'Com desconto', child: SummaryRowComponent(viewModel: SummaryRowFactory.discounted(label: 'Taxa de entrega', value: r'$ 1.00', previousValue: r'$ 2.00'))),
            ShowcaseItem(caption: 'Total', child: SummaryRowComponent(viewModel: SummaryRowFactory.total(label: 'Total', value: r'$ 5.53'))),
          ],
        ),
      ],
    );
  }
}

// ================================================================ Feedback

class FeedbackPage extends StatelessWidget {
  const FeedbackPage({super.key});

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Feedback',
      children: [
        ShowcaseSection(
          title: 'Step progress',
          wrap: false,
          items: [
            for (var step = 1; step <= 4; step++)
              ShowcaseItem(caption: 'Etapa $step de 4', child: StepProgressComponent(viewModel: StepProgressFactory.orderStatus(completedSteps: step))),
          ],
        ),
        ShowcaseSection(
          title: 'Status card',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Status do pedido', child: StatusCardComponent(viewModel: StatusCardFactory.orderStatus(title: 'Saiu para entrega', message: 'Vamos entregar no menor tempo possível.'))),
            ShowcaseItem(caption: 'Entregador', child: StatusCardComponent(viewModel: StatusCardFactory.courier(name: 'Brooklyn Simmons', role: 'Entregador parceiro', onCall: _noop))),
          ],
        ),
        ShowcaseSection(
          title: 'State view',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Vazio', child: StateViewComponent(viewModel: StateViewFactory.empty(title: 'Sua sacola está vazia', message: 'Escolha um café no cardápio.', actionLabel: 'Ver cardápio', onAction: _noop))),
            ShowcaseItem(caption: 'Erro', child: StateViewComponent(viewModel: StateViewFactory.error(message: 'Sem conexão.', onRetry: _noop))),
          ],
        ),
        ShowcaseSection(
          title: 'App message (SnackBar)',
          items: [
            for (final (label, vm) in [
              ('Info', AppMessageFactory.info('Nenhuma notificação por enquanto.')),
              ('Sucesso', AppMessageFactory.success('Caffe Mocha adicionado à sacola.')),
              ('Erro', AppMessageFactory.error('E-mail ou senha incorretos.')),
            ])
              ShowcaseItem(
                caption: 'Toque para ver',
                child: ActionButtonComponent(
                  viewModel: ActionButtonFactory.outline(
                    label: label,
                    onPressed: () => AppMessageComponent.show(context, vm),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ================================================================== Conta (005, 021-A)

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  String _password = 'cafe';
  String _code = '';

  @override
  Widget build(BuildContext context) {
    return CatalogScaffold(
      title: 'Conta',
      children: [
        ShowcaseSection(
          title: 'Avatar',
          items: [
            for (final size in AvatarSize.values)
              ShowcaseItem(caption: 'Iniciais ${size.name}', child: AvatarComponent(viewModel: AvatarFactory.make(name: 'Ana Souza', size: size))),
          ],
        ),
        ShowcaseSection(
          title: 'Regras da senha (interativo)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Digite uma senha',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(onChanged: (v) => setState(() => _password = v), decoration: const InputDecoration(hintText: 'cafe')),
                  const SizedBox(height: AppSpacing.xs),
                  PasswordRulesComponent(viewModel: PasswordRulesFactory.forPassword(_password)),
                ],
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Google e Apple',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Google', child: ProviderButtonComponent(viewModel: ProviderButtonFactory.google(onPressed: _noop))),
            ShowcaseItem(caption: 'Apple', child: ProviderButtonComponent(viewModel: ProviderButtonFactory.apple(onPressed: _noop))),
            ShowcaseItem(caption: 'Carregando', child: ProviderButtonComponent(viewModel: ProviderButtonFactory.google(isLoading: true))),
          ],
        ),
        ShowcaseSection(
          title: 'Perfil (010)',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Caneca sem foto (iniciais)', child: ProfileMugComponent(viewModel: ProfileMugFactory.make(name: 'Ana Souza', onTap: _noop))),
            ShowcaseItem(
              caption: 'Pedido no histórico',
              child: SizedBox(
                width: 340,
                child: OrderHistoryTileComponent(
                  viewModel: OrderHistoryTileFactory.make(
                    number: '1001',
                    dateLabel: '03/12/2026',
                    itemsLabel: 'Caffe Mocha M ×2 + 1 item',
                    totalLabel: r'R$ 25,90',
                    statusLabel: 'Entregue',
                    tone: OrderStatusTone.ok,
                    onTap: _noop,
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Cupom (022-B)',
              child: SizedBox(
                width: 340,
                child: CouponTileComponent(
                  viewModel: CouponTileFactory.available(
                      code: 'BEMVINDO10', rule: '10% no pedido', dateLabel: 'Válido até 31/12', expiresToday: true, onUse: _noop),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Atalhos',
              child: SizedBox(
                width: 340,
                child: Column(children: [
                  ShortcutRowComponent(viewModel: ShortcutRowFactory.make(icon: Icons.favorite_border_rounded, label: 'Favoritos', onTap: _noop)),
                  ShortcutRowComponent(viewModel: ShortcutRowFactory.make(icon: Icons.dark_mode_outlined, label: 'Tema escuro', trailing: 'Desligado', onTap: _noop)),
                  ShortcutRowComponent(viewModel: ShortcutRowFactory.make(icon: Icons.logout_rounded, label: 'Sair', destructive: true, onTap: _noop)),
                ]),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Painel de ADM (024)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Índices do dia',
              child: SizedBox(
                width: 340,
                child: Row(children: [
                  Expanded(
                    child: StatTileComponent(
                      viewModel: StatTileFactory.make(
                          value: r'R$ 52,60', label: 'Vendas hoje', icon: Icons.payments_outlined, onTap: _noop),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: StatTileComponent(
                      viewModel: StatTileFactory.make(
                          value: '2', label: 'Análises pendentes', icon: Icons.fact_check_outlined, highlight: true, onTap: _noop),
                    ),
                  ),
                ]),
              ),
            ),
            ShowcaseItem(
              caption: 'Item do menu',
              child: SizedBox(
                width: 340,
                child: AdminMenuTileComponent(
                  viewModel: AdminMenuTileFactory.make(
                      icon: Icons.receipt_long_outlined, title: 'Pedidos', subtitle: 'Do dia, em aberto e por etapa', count: 3, onTap: _noop),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Registro de ações',
              child: SizedBox(
                width: 340,
                child: AuditEntryTileComponent(
                  viewModel: AuditEntryTileFactory.make(
                    actionLabel: 'Avançou a etapa do pedido',
                    adminUsername: 'admin',
                    dateLabel: '04/12 14:30',
                    targetLabel: 'Pedido 1003',
                    before: const {'status': 'placed'},
                    after: const {'status': 'preparing'},
                  ),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Chat da entrega (029)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Conversa',
              child: SizedBox(
                width: 340,
                child: Column(children: [
                  ChatBubbleComponent(
                      viewModel: ChatBubbleFactory.make(body: 'Estou a 5 minutos', time: '14:32', mine: false, authorName: 'Carlos')),
                  ChatBubbleComponent(viewModel: ChatBubbleFactory.make(body: 'Portão azul, casa 10', time: '14:33', mine: true)),
                  ChatBubbleComponent(
                      viewModel: ChatBubbleFactory.make(
                          body: 'Pode descer?', time: '14:34', mine: true, status: ChatBubbleStatus.failed, onRetry: _noop)),
                ]),
              ),
            ),
            ShowcaseItem(
              caption: 'Respostas rápidas e campo',
              child: SizedBox(
                width: 340,
                child: Column(children: [
                  QuickRepliesComponent(
                      viewModel: QuickRepliesFactory.make(replies: const ['Cheguei', 'Estou a 5 minutos', 'Pode descer?'], onSelected: (_) {})),
                  ChatComposerComponent(viewModel: ChatComposerFactory.make(onSend: (_) {})),
                ]),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Painel do entregador (028)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Entrega disponível',
              child: SizedBox(
                width: 340,
                child: DeliveryCardComponent(
                  viewModel: DeliveryCardFactory.make(
                    title: 'Plano Diretor Sul',
                    lines: const ['1,2 km da loja', '1 item · esperando há 6 min'],
                    actions: const [DeliveryCardAction(label: 'Pegar entrega', onTap: _noop, primary: true)],
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Botões grandes',
              child: SizedBox(
                width: 340,
                child: Column(children: [
                  BigActionButtonComponent(
                      viewModel: BigActionButtonFactory.make(label: 'Cheguei', icon: Icons.flag_rounded, onPressed: _noop)),
                  const SizedBox(height: 8),
                  BigActionButtonComponent(
                    viewModel: BigActionButtonFactory.make(
                        label: 'Abrir no app de navegação', icon: Icons.navigation_rounded, tone: BigActionTone.success, onPressed: _noop),
                  ),
                ]),
              ),
            ),
            ShowcaseItem(
              caption: 'Resultado na porta',
              child: SizedBox(
                width: 340,
                child: OutcomeSheetComponent(
                  viewModel: OutcomeSheetFactory.make(title: 'Como foi na porta?', options: const [
                    OutcomeOption(label: 'Cliente recebeu', icon: Icons.check_circle_rounded, tone: BigActionTone.success, onSelected: _noop),
                    OutcomeOption(label: 'Cliente ausente', icon: Icons.person_off_rounded, tone: BigActionTone.warning, onSelected: _noop),
                    OutcomeOption(label: 'Recusado', icon: Icons.block_rounded, tone: BigActionTone.danger, onSelected: _noop),
                  ]),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Painel de ADM: monitoramento (027)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Resumo do período',
              child: SizedBox(
                width: 340,
                child: MoneySummaryCardComponent(
                  viewModel: MoneySummaryCardFactory.make(
                    title: 'Últimos 7 dias',
                    rows: const [
                      MoneySummaryRow(label: 'Faturamento', value: r'R$ 412,80'),
                      MoneySummaryRow(label: 'Reembolsos', value: r'R$ 14,90'),
                      MoneySummaryRow(label: 'Custo', value: r'R$ 141,30'),
                      MoneySummaryRow(label: 'Lucro', value: r'R$ 256,60', strong: true),
                    ],
                    warning: '1 produto sem custo: o lucro pode estar maior que o real.',
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Gráfico (faturamento e lucro)',
              child: SizedBox(
                width: 340,
                child: BarChartComponent(
                  viewModel: BarChartFactory.make(points: [
                    for (final (i, v) in const [(0, 0.0), (1, 29.8), (2, 59.6), (3, 14.9), (4, 0.0), (5, 44.7), (6, 32.7)].indexed)
                      BarChartPoint(
                        label: '0${i + 1}/12',
                        primary: v.$2,
                        secondary: v.$2 * 0.6,
                        primaryText: 'R\$ ${v.$2.toStringAsFixed(2)}',
                        secondaryText: 'R\$ ${(v.$2 * 0.6).toStringAsFixed(2)}',
                      ),
                  ]),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Ranking',
              child: SizedBox(
                width: 340,
                child: RankingListComponent(
                  viewModel: RankingListFactory.make(title: 'Mais pedidos', entries: const [
                    RankingEntry(title: 'Caffe Mocha', detail: r'R$ 119,20', value: '8 un.'),
                    RankingEntry(title: 'Americano', detail: r'R$ 49,50', value: '5 un.'),
                    RankingEntry(title: 'Flat White', detail: r'R$ 38,70', value: '3 un.'),
                  ]),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Status do serviço',
              child: SizedBox(
                width: 340,
                child: Column(children: [
                  HealthRowComponent(viewModel: HealthRowFactory.make(label: 'Banco de dados', state: 'ok', latencyMs: 3)),
                  HealthRowComponent(viewModel: HealthRowFactory.make(label: 'Serviço de CEP', state: 'fallback')),
                  HealthRowComponent(viewModel: HealthRowFactory.make(label: 'Serviço de mapa', state: 'down')),
                ]),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Painel de ADM: pessoas (026)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Usuário',
              child: SizedBox(
                width: 340,
                child: UserRowTileComponent(
                  viewModel: UserRowTileFactory.make(
                      name: 'Ana Souza', username: 'ana', email: 'ana@coffee.dev', status: 'under_review', role: 'cliente', onTap: _noop),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Moderação',
              child: SizedBox(
                width: 340,
                child: RatingModerationTileComponent(
                  viewModel: RatingModerationTileFactory.make(
                    title: 'Caffe Mocha',
                    author: 'Ana S.',
                    date: '04/12',
                    stars: 5,
                    comment: 'Cremoso e quente.',
                    featured: true,
                    actions: const [RatingModerationAction(label: 'Bloquear', onTap: _noop, destructive: true)],
                  ),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Painel de ADM: operação (025)',
          wrap: false,
          items: [
            ShowcaseItem(
              caption: 'Produto do cardápio',
              child: SizedBox(
                width: 340,
                child: AdminProductTileComponent(
                  viewModel: AdminProductTileFactory.make(
                    name: 'Caffe Mocha',
                    category: 'Clássicos',
                    prices: const [r'P R$ 12,90', r'M R$ 14,90', r'G R$ 17,90'],
                    status: AdminProductTileStatus.active,
                    hasLoss: true,
                    onTap: _noop,
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Preço e custo (prejuízo)',
              child: SizedBox(
                width: 340,
                child: PriceCostRowComponent(
                  viewModel: PriceCostRowFactory.make(title: 'G · 350 ml', price: '10,00', cost: '11,20'),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Fila de revisão',
              child: SizedBox(
                width: 340,
                child: ReviewQueueTileComponent(
                  viewModel: ReviewQueueTileFactory.make(
                    reason: 'divergence',
                    orderLabel: 'Pedido 1003',
                    customer: 'Ana Souza',
                    total: r'R$ 32,80',
                    waiting: const Duration(minutes: 25),
                    onTap: _noop,
                  ),
                ),
              ),
            ),
            ShowcaseItem(
              caption: 'Compatibilidade do cupom',
              child: SizedBox(
                width: 340,
                child: CompatibilityPickerComponent(
                  viewModel: CompatibilityPickerFactory.make(groups: [
                    CompatibilityGroup(
                      title: 'Tipos',
                      options: const [
                        CompatibilityOption(id: 'c1', label: 'Clássicos', isSelected: false),
                        CompatibilityOption(id: 'c2', label: 'Gelados', isSelected: true),
                      ],
                      onToggle: (_) {},
                    ),
                    CompatibilityGroup(
                      title: 'Tamanhos',
                      options: const [
                        CompatibilityOption(id: 'S', label: 'P', isSelected: false),
                        CompatibilityOption(id: 'M', label: 'M', isSelected: false),
                        CompatibilityOption(id: 'L', label: 'G', isSelected: true),
                      ],
                      onToggle: (_) {},
                    ),
                  ]),
                ),
              ),
            ),
          ],
        ),
        ShowcaseSection(
          title: 'Código de 6 dígitos',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Digitado: $_code', child: CodeInputComponent(viewModel: CodeInputFactory.sixDigits(onChanged: (v) => setState(() => _code = v)))),
            ShowcaseItem(caption: 'Erro', child: CodeInputComponent(viewModel: CodeInputFactory.sixDigits(onChanged: (_) {}, errorText: 'Código inválido ou vencido. Peça um novo.'))),
          ],
        ),
        ShowcaseSection(
          title: 'Rodapé de estudo',
          wrap: false,
          items: [
            ShowcaseItem(caption: 'Claro', child: StudyFooterComponent(viewModel: StudyFooterFactory.make(onTerms: _noop, onPrivacy: _noop, onCredits: _noop))),
            ShowcaseItem(
              caption: 'Sobre o herói',
              child: Container(
                color: context.colors.heroStart,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: StudyFooterComponent(viewModel: StudyFooterFactory.make(onTerms: _noop, onPrivacy: _noop, onCredits: _noop), onDark: true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Matriz de exemplo (25 × 25) com os três quadrados de posição, só para o Sample App: o app
/// recebe a matriz real do servidor.
final List<String> _sampleQrRows = [
  for (var y = 0; y < 25; y++)
    [
      for (var x = 0; x < 25; x++)
        () {
          for (final (ox, oy) in const [(0, 0), (18, 0), (0, 18)]) {
            final dx = x - ox, dy = y - oy;
            if (dx >= 0 && dx < 7 && dy >= 0 && dy < 7) {
              return dx == 0 || dx == 6 || dy == 0 || dy == 6 || (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4) ? '1' : '0';
            }
          }
          return (x * 7 + y * 13) % 5 < 2 ? '1' : '0';
        }(),
    ].join(),
];
