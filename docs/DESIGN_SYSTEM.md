# Design System — Coffee Shop

Pacote: `packages/design_system` · Sample App: `packages/design_system/example`

Padrão visual: a **prévia 04** (`/visual-nao-implementado-04`, constitution 2.0.0). O Design System
**mora no git** (este pacote) e é a fonte da verdade do código; a prévia decide como fica e as specs
o que acontece. Ponto de partida histórico: Figma **"Coffee Shop Mobile App Design (Community)"**
(`JpAfa1wvkvsNYCqNHDupoe`), páginas *Styleguide* e *Visual*. Uma nova versão visual vira uma nova
prévia (`-05`), aprovada pelo dono, e depois é convertida aqui.

```dart
import 'package:design_system/design_system.dart';
```

## 1. Tema

### 1.1 Cores — paleta do Figma

Estilos "Color Foundation" do arquivo, em `AppColors`:

| Figma | Hex | `AppColors` |
|---|---|---|
| Brown/Normal | `#C67C4E` | `brownNormal` |
| Brown/Light | `#F9F2ED` | `brownLight` |
| Grey/Normal | `#313131` | `greyNormal` |
| Grey/Normal :hover | `#2A2A2A` | `greyNormalHover` |
| Grey/Normal :active | `#242424` | `greyNormalActive` |
| Grey/Dark :active | `#050505` | `greyDarkActive` |
| Grey/Light :hover | `#909090` | `greyLightHover` |
| Grey/Lighter | `#A2A2A2` | `greyLighter` |
| Surface/White | `#FFFFFF` | `surfaceWhite` |
| Surface/White :active | `#EDEDED` | `surfaceWhiteActive` |
| Surface/Light | `#F9F9F9` | `surfaceLight` |
| Surface/Light :active | `#E3E3E3` | `surfaceLightActive` |
| Surface/Normal :active | `#D8D8D8` | `surfaceNormalActive` |
| Promo (tag do banner) | `#ED5151` | `red` |

### 1.2 Cores — tokens semânticos (o que os componentes usam)

Componentes nunca usam hexadecimal: leem papéis com `context.colors.<papel>`.
O tema escuro é uma **extensão** deste projeto (o Figma só tem o claro).

| Token | Claro | Escuro | Uso |
|---|---|---|---|
| `primary` | `#C67C4E` | `#C67C4E` | Botões, preço, item ativo |
| `onPrimary` | `#FFFFFF` | `#FFFFFF` | Conteúdo sobre `primary` |
| `primaryContainer` | `#F9F2ED` | `#3B2A20` | Chip de tamanho selecionado |
| `onPrimaryContainer` | `#C67C4E` | `#E9B48F` | |
| `background` | `#F9F9F9` | `#141110` | Fundo das telas |
| `surface` | `#FFFFFF` | `#211C19` | Cards, barras, campos |
| `surfaceVariant` | `#EDEDED` | `#2E2723` | Segmented control, chip inativo |
| `textPrimary` | `#242424` | `#F5EDE8` | Títulos |
| `textBody` | `#313131` | `#E3D8D1` | Corpo |
| `textSecondary` | `#A2A2A2` | `#A89C94` | Legendas |
| `textMuted` | `#909090` | `#A89C94` | Rótulos discretos ("Preço") |
| `border` | `#E3E3E3` | `#3D342E` | Bordas e divisores |
| `outline` | `#A2A2A2` | `#A89C94` | Botão outline |
| `heroStart` → `heroEnd` | `#111111` → `#313131` | `#080706` → `#1E1A17` | Gradiente do cabeçalho da Home |
| `heroSurface` | `#2A2A2A` | `#2A2420` | Busca e botões sobre o cabeçalho |
| `onHero` / `onHeroMuted` | `#FFFFFF` / `#D8D8D8` | `#F5EDE8` / `#E3D8D1` | Texto sobre o cabeçalho |
| `danger` | `#D6453D` | `#D6453D` | Erros (prévia 04; o selo "Promo" fica `#ED5151`) |
| `success` | `#2E9E6A` | `#2E9E6A` | Sucesso, progresso do pedido (prévia 04) |
| `star` | `#FBBE21` | `#FBBE21` | Estrela da avaliação |
| `coffee` / `coffeeDeep` | `#7A4527` / `#4A2A18` | `#7A4527` / `#5A3420` | Café das animações de estado (líquido, poça, café passando) |
| `crema` | `#E9D2BE` | `#E9D2BE` | Vapor e espuma |
| `milk` | `#FFF8EE` | `#FFF8EE` | "Certo" de leite e o X do pagamento; texto sobre o líquido |
| `porcelain` / `porcelainLine` | `#F5EDE8` / `#C9B8AC` | `#E9DED6` / `#6B5546` | Xícara e pires |
| `signGlow` | `#E2C88F` | `#E2C88F` | Luz do letreiro e do Wi-Fi de vapor |
| `smoke` | `#8E1E18` | `#B3261E` | Fumaça vermelha do pagamento recusado |

As cores das animações vêm da prévia `/visual-nao-implementado-04` (spec 003, T002).

### 1.2.1 Cores das cenas — `context.sceneColors`

Cores fixas da prévia 04, iguais nos dois temas (`AppSceneColors`). Componentes e primitivas
leem por `context.sceneColors.<papel>`, nunca por `AppColors` ou hexadecimal.

| Papel | Valor | Uso |
|---|---|---|
| `stageStart` → `stageEnd` (`stageGradient`) | `#131313` → `#3A2A20` | Palco escuro do loading em tela inteira e do sem internet |
| `stageSolid` | `#141110` | Palco do fora do ar |
| `onStage` / `onStageTitle` / `onStageMuted` / `onStageBody` | `#FFFFFF` / `#F5EDE8` / `#C9B8AC` / `#A89C94` | Textos e botão de vidro sobre o palco |
| `signBoard` / `signBorder` / `signPole` | `#211C19` / `#3D342E` / `#555555` | Letreiro "CAFÉ" |
| `cupOff` | `#6E625B` | Xícara apagada que cai do letreiro |
| `coffeeTop` / `coffeeRim` | `#8B5232` / `#5A3420` | Topo do líquido e borda da xícara |
| `latteBackground` | `#F3E9E1` | Fundo creme do pagamento aprovado |
| `cremaLight` / `cremaMid` / `cremaEdge` | `#D9A77C` / `#B9774C` / `#7A4527` | Crema e vapor |
| `smokeBright` / `smokeBase` / `smokePuffCenter` / `smokePuff` | `#C8352C` / `#2A1A18` / `#E0483E` / `#B3261E` | Fumaça do pagamento recusado |
| `bannerStart` / `bannerEnd` / `bannerCup` | `#5C3B28` / `#E8B48F` / anéis | Banner da Home (gradiente com `primary`) |
| `promoTag` | `#ED5151` | Selo "Promo" |
| `coffeeArt` | 4 variantes de anéis | `CoffeeArt` (café visto de cima) |
### 1.3 Tipografia — Sora

| Token | Tamanho / peso / altura | Exemplo no Figma |
|---|---|---|
| `display` | 32 · SemiBold · 1.5 | "Fall in Love with Coffee..." |
| `bannerTitle` | 32 · SemiBold · 1.25 | "Buy one get one FREE" |
| `headline` | 20 · SemiBold · 1.5 | Nome no Detail |
| `title` | 16 · SemiBold · 1.5 | Títulos de seção, nome no card, botões |
| `titleSmall` | 14 · SemiBold · 1.5 | Endereço, linha de desconto |
| `body` | 14 · Regular · 1.5 | Categorias, resumo |
| `bodyLight` | 14 · Light · 1.5 | Descrição do produto |
| `caption` | 12 · Regular · 1.2 | "Deep Foam", "Location" |
| `captionStrong` | 12 · SemiBold · 1.5 | Valor do pagamento |
| `price` | 18 · SemiBold · 1.5 | "$ 4.53" |
| `button` | 16 · SemiBold · 1.5 | Botões grandes |
| `buttonSmall` | 12 · Regular · 1.2 | Botões outline |
| `tiny` | 8 · SemiBold · 1.5 | Nota no selo de avaliação |

### 1.4 Espaçamento, raios e sombras

- **`AppSpacing`**: `xxs 4 · xs 8 · sm 12 · md 16 · lg 24 · xl 32 · xxl 48`. Margem lateral das telas = `lg` (24).
- **`AppRadius`**: `xs 6` (aba de categoria) · `sm 8` (botão "+", miniatura) · `md 12` (busca, chip de tamanho, foto) · `lg 16` (card, botão principal, banner) · `xl 24` (barra inferior) · `pill`.
- **`AppShadows`**: `card`, `bottomBar`.

## 2. Padrão dos componentes

Cada componente vive em `lib/src/components/<nome>/` com três arquivos:

| Arquivo | Papel |
|---|---|
| `<nome>_view_model.dart` | Classe `@immutable` com os **dados e o estado** de uma instância (texto, habilitado, selecionado...) e os **callbacks delegados** (`onPressed`, `onChanged`...) |
| `<nome>_factory.dart` | **Factory**: métodos estáticos que criam as variantes válidas do Figma (`primary`, `addItem`, `size`...) |
| `<nome>_component.dart` | `Widget` que **só desenha** a ViewModel, lendo cores por `context.colors` |

Fluxo: **ViewModel da cena → Factory → ViewModel do componente → Component → Widget**.

```dart
// Na ViewModel da cena:
ActionButtonViewModel get buyButton => ActionButtonFactory.primary(
      label: 'Comprar agora',
      isEnabled: product.isAvailable,
      onPressed: buyNow, // Delegate: o botão não sabe o que acontece
    );

// Na View:
ActionButtonComponent(viewModel: vm.buyButton)
```

**Primitivas** (`lib/src/primitives/`) são peças visuais pequenas, sem ViewModel:
`ProductImage`, `RatingLabel`, `SectionTitle`, `InsetDivider`, `SectionBreak`.

## 3. Catálogo de componentes

| Componente | Factory → variantes | Origem (Figma / prévia 04) |
|---|---|---|
| **ActionButton** | `primary`, `secondary`, `outline`, `addItem`, `filter`, `back`, `favorite`, `ghostIcon`, `heroIcon`, `bag` (sacola com o número, `badgeCount`; `onHero` sobre o cabeçalho da Home, 007), `milk` (leite; `onSmoke` sobre a fumaça), `glass` (vidro sobre o palco) · estados: habilitado, desabilitado, carregando | Get Started, Buy Now, Order, "+", Filter, Back, Favourite, Edit Address |
| **AppTextField** | `email`, `password` (mostrar/ocultar), `text`, `identifier` ("E-mail ou usuário", 005), `number` (só dígitos e hífen, CEP da 014-A), `search`, `card(kind: cardNumber / cardExpiry / cardCvv)` (cadastro de cartão, 011-A: só dígitos, sem sugestões; CVV oculto) · `maxLength` com contador (observação da 023) · estado de erro | Search coffee (+ Login, criado com o DS) |
| **SelectableChip** | `category`, `size` (com a legenda do volume, "250 ml", 006) · selecionado / normal / desabilitado | All Coffee · Machiato…, S/M/L |
| **CategoryTabs** | `make` (composto de SelectableChip) | Category |
| **SegmentedControl** | `deliveryType`, `options` | Deliver / Pick Up |
| **BottomNavBar** | `coffeeShop` (5 abas desde a 031: Início, Catálogo, Favoritos, Sacola com contador, Notificações) | Button Icon |
| **TopBar** | `back`, `title`, `detail` · `withBag(...)` põe a sacola à direita (007 D-C) | Detail / Order header |
| **ProductCard** | `make`, `unavailable` | Product |
| **PromoBanner** | `make` | Banner |
| **FeatureBadge** | `fastDelivery`, `qualityBean`, `extraMilk`, `fromCode` | Superiority |
| **QuantityStepper** | `cartItem` | Add Item (− 1 +) |
| **CartItemTile** | `make` (contém um QuantityStepper); com `customizationSummary` mostra o resumo da personalização e, com `onEdit`, o botão "Editar" (023) | Checkout Product |
| **ActionTile** | `discount`, `paymentMethod` | Discount, Payment Method |
| **SummaryRow** | `line`, `discounted`, `total` | Payment Summary |
| **StepProgress** | `orderStatus` | Barra de 4 etapas (Delivery) |
| **StatusCard** | `orderStatus`, `courier` | Delivered your order, Driver |
| **StateView** | `loading`, `loadingCompact`, `empty`, `error`, `notFound`, `unavailable`, `serverDown`, `noInternet` · recuperação animada (`onAnimatedRetry`) e volta da rede (`networkRestored`) | (estados não felizes, spec 003) |
| **PaymentResult** | `approved`, `declined`, `refunded` (tela inteira; não avança sozinho; saída contínua) | (resultado do pagamento, spec 003) |
| **CartPanel** | `make(count, lines, subtotalLabel, ...)`: título "Sua sacola (n)", linhas com `CartItemTile`, subtotal, "Ver carrinho completo" · estados carregando, vazio, erro com "Tentar novamente", aviso (sem endereço) e barra fina de "salvando" | Carrinho lateral (007, prévia 04) |
| **PaymentMethodTile** | `pix`, `credit`, `debit`, `savedCard(label, holderAndExpiry)` · selecionado / normal | Forma de pagamento e cartão salvo (007) |
| **PixQrCode** | `awaiting(rows)`, `inactive(rows)` (esmaecido): desenha a matriz do servidor com `CustomPainter`, **preto no branco nos dois temas**, com a margem de 4 módulos | QR Code do Pix (015) |
| **CardPreview** | `make(brand, brandLabel, digits, holder, expiry)`: frente do cartão com o número em grupos de 4 (o que falta em "•"), "NOME IMPRESSO" e "MM/AA" quando vazios, cores por bandeira (`sceneColors.cardGradient`, iguais nos dois temas); nunca o código de segurança | Cadastro de cartão (011-A) |
| **PromotionCard** | `make(tag, title, rule, endsAt, couponCode, isSaved, hasProducts, isHighlighted)`: selo, título, regra, "Válido até DD/MM" e o código; "Salvar cupom" vira "Salvo"; "Ver cafés" só com participantes; o destaque usa o gradiente do banner | Promoções (022-A) |
| **CouponSheet** | `make(coupons, code, errorText, appliedCode, applyingCode, now)`: folha "Adicionar cupom" com o campo, "Aplicar" e "Seus cupons" (regra, "Vence em DD/MM" ou "Vence hoje", "Usar"; o aplicado aparece como "Aplicado") | Pedido (022-A) |
| **ExtraStepperRow** | `make(name, priceLabel, quantity, max, isAvailable)`: nome, "+ R$ 3,00" e `QuantityStepper` de 0 ao limite; no limite o "+" para e aparece "Máximo 2"; indisponível mostra "Esgotado" | Adicionais nos detalhes do café (023) |

`PaymentResult` ganhou `pixExpired` ("O Pix expirou. Nenhum valor foi cobrado.", "Gerar novo
Pix" + "Voltar ao carrinho"; destino `PaymentDestination.renewPix`), 015.
| **CoffeePass** | `recovery` → `CoffeePassTransition.play` (café passando por cima de tudo) | (spec 003) |
| **AppMessage** | `info`, `success`, `error` → `AppMessageComponent.show` | (SnackBar) |
| **Avatar** | `make(name, image, size)` · tamanhos `small` (40), `medium` (64), `large` (96); sem foto, as iniciais (`initialsOf`) | Boas-vindas, tela de senha e cadastro (005, grupo 1 da prévia 04) |
| **PasswordRules** | `forPassword(senha)`: 8 a 72 caracteres, uma letra, um número; cada regra marcada quando cumprida | Cadastro e nova senha (005) |
| **ProviderButton** | `google`, `apple` · estado carregando | "Continuar com Google/Apple" (005, simulado) |
| **CodeInput** | `sixDigits` (6 dígitos, só números) · estado de erro | Código da recuperação de senha (005) |
| **BeanScale** | `index(label, value)`: rótulo, 5 grãos (cheio, meio, vazio) e o valor ("3,5") | Índices dos detalhes (006, prévia 04) |
| **BeanCard** | `make(name, origin, roast, artKey)`: saco de grãos, "GRÃO", nome e "Origem: MG · torra média" | Cartão do grão (006) |
| **RatingSummary** | `make(average, count)`, `empty()` ("Ainda sem avaliações") | Resumo das avaliações (006) |
| **ReviewTile** | `make(authorName, rating, dateLabel, comment, verifiedPurchase, hidden)`: o texto aparece literalmente; selo "Comprou este café" e "Oculta pela moderação" (019) | Avaliação (006, 019) |
| **RecommendationDialog** | `make(productName, basedOn, relation, ...)`: "INDICAÇÃO DO DIA", café, motivo, "Ver café" e "Agora não" | Popup da Home (006) |
| **ProductListTile** | `make` (coração com `isFavorite`, "+" com `onAdd`), `unavailable` (esmaecido, sem "+") | Favoritos (006), busca e catálogo (031) |
| **SearchBar** | `homeTrigger` (só aparência, abre a busca), `active` (voltar, "×", até 50 caracteres) | Barra de busca (031) |
| **SearchHistoryList** | `recent(entries, onSelected, onClear)`: "Buscas recentes" e "Limpar" | Histórico da busca (031) |
| **StudyFooter** | `make(onTerms, onPrivacy, onCredits)`: "Projeto de estudo · sem fins comerciais" e os links Termos, Privacidade e Créditos | Rodapé do login, do cadastro e do aceite (021-A) |
| **SimpleMap** | `delivery(store, destination, route, courier, onRetry)`, `pickUp(store)` ("Retire aqui"); fundo em grade, trajeto, loja, destino, entregador e o aviso "Mapa simplificado" com "Tentar de novo". Desenhado com `CustomPainter`, sem rede | Plano B do mapa da entrega (008) |
| **MapSummary** | `make(stage, distanceMeters, etaMinutes, courierName)`: etapa e "3,2 km · 12 min" | Acompanhamento (008) |
| **ProgressSteps** | `make(labels, current)`: barras cheia/atual/vazia (5 na entrega, 3 na retirada), enchendo em sequência; rótulo da etapa atual | Detalhamento do pedido (016) |
| **OrderItemTile** | `make(name, size, sizeMl, quantity, lineTotal, imageUrl, customization)`: foto, "M · 250 ml · 2x", preço e personalização | Detalhamento do pedido (016) |
| **OrderCancelled** | `make(onViewOrder, onBackToMenu)`: tela inteira com a animação `order_cancelled`, "Pedido cancelado com sucesso.", "Ver pedido" e "Voltar ao cardápio" | Cancelar pedido (017) |
| **RatingForm** | `make(title, subtitle, rating, comment, commentCount, maxLength, errorText, isSaving, onRatingChanged, onCommentChanged, onSubmit)`: 5 estrelas de entrada ("N de 5 estrelas" no leitor de tela), comentário com contador "N/250" (em caracteres como o cliente vê), erro e "Enviar avaliação" com loading; o botão só liga com nota | Avaliação do pedido e dos cafés (019) |
| **ActionButton** (secundário) | `secondary(isLoading)`: loading compacto também no botão secundário (018) | Baixar comprovante e nota |
| **NotificationTile** | `make(type, title, body, timeLabel, unread, onTap)`: ícone do tipo, título, texto e "há 5 min" (texto literal); não lida com fundo destacado, negrito e o ponto | Notificações (020) |
| **NotificationBanner** | `make(type, title, body, extraCount, onTap, onDismiss)`: o cartão do aviso curto no topo, "+N" quando vieram várias (quem mostra e conta os 4 s é o app) | Aviso curto (020) |
| **BottomNavBar** (contador) | `BottomNavItem.badgeMax`: o contador das notificações para em "9+"; a Sacola mostra o número | Barra inferior (020) |
| **ProfileMug** | `make(name, image, size, onTap)`: a caneca vista de cima (`profile_mug`) com a foto recortada em círculo pelo centro; sem foto ou com falha, as iniciais | Perfil e Editar perfil (010) |
| **OrderHistoryTile** | `make(number, dateLabel, itemsLabel, totalLabel, statusLabel, tone, onTap)`: "Pedido 1001 · data", resumo dos itens, total e a etiqueta da situação (neutra, verde ou vermelha) | Histórico de compras (010) |
| **ShortcutRow** | `make(icon, label, trailing, destructive, onTap)`: atalho da conta com seta; destrutivo ("Sair") em vermelho, sem seta | Atalhos do perfil (010) |
| **SavedCardTile** | `make(brandLabel, last4, holderName, expiry, isRemoving, onRemove)`: mini cartão, "Visa •••• 4242", nome e validade e a lixeira ("Remover Visa •••• 4242" no leitor de tela) | Meus cartões (011-B) |
| **CouponTile** | `available(code, rule, dateLabel, expiresToday, isLoading, onUse)` e `past(code, rule, dateLabel)`: o código em destaque, a regra, a validade, "Vence hoje" e "Usar"; usados e vencidos esmaecidos, sem botão | Meus cupons (022-B) |
| **StatTile** | `make(value, label, icon, highlight, onTap)`: um índice com valor grande e rótulo; `highlight` em destaque; sem `onTap` não é tocável | Início do Painel de ADM (024) |
| **AdminMenuTile** | `make(icon, title, subtitle, count, onTap)`: item do menu do ADM com seta e contador (acima de 99 mostra `99+`) | Menu do Painel de ADM (024) |
| **AuditEntryTile** | `make(actionLabel, adminUsername, dateLabel, targetLabel, before, after)`: linha do registro de ações; antes e depois viram linhas de texto simples (até 600 caracteres) | Registro de ações (024) |
| **AdminProductTile** | `make(name, category, prices, status, hasLoss, onTap)`: produto do cardápio com o selo da situação (Ativo, Indisponível, Arquivado), os preços por tamanho e o aviso "Este tamanho dá prejuízo." | Cardápio do ADM (025) |
| **PriceCostRow** | `make(title, price, cost, ..., included, onIncludedChanged, extraField)`: preço e custo de um tamanho com interruptor "vende este tamanho", campo extra (ml), margem e o aviso de prejuízo; `parse` e `money` para os valores digitados | Formulário do produto (025) |
| **ReviewQueueTile** | `make(reason, orderLabel, customer, total, waiting, onTap)`: pedido da fila de revisão com a faixa da prioridade (divergência em vermelho, não recebido em âmbar, aguardando em cinza) e "Na fila há ..." | Revisões (025) |
| **CompatibilityPicker** | `make(groups, locked, warning)`: grupos de opções marcáveis (tipos, tamanhos, produtos) com o resumo por "e"; travado mostra o motivo e não responde | Formulário do cupom (025) |
| **AppTextField `money`** | `AppTextFieldFactory.money(label, ...)`: teclado decimal, só dígitos e vírgula | Valores do Painel de ADM (025) |
| **StatusBadge** | `make(label, tone)` e `forAccount(status, role, locked)`: selo de situação (Ativa, Suspensa, Em análise, Bloqueada por tentativas) e papel (ADM, Entregador) | Painel de ADM (026) |
| **UserRowTile** | `make(name, username, email, status, role, locked, onTap)`: conta na lista de usuários ou de entregadores, com os selos | Usuários e Entregadores (026) |
| **RatingModerationTile** | `make(title, author, date, stars, comment, blocked, featured, blockReason, actions)`: avaliação na moderação com selos, motivo interno e ações | Avaliações (026) |
| **ReviewTile `featured`** | "Em destaque" na avaliação escolhida pela loja | Detalhes do produto (026) |
| **MoneySummaryCard** | `make(title, rows, warning)`: resumo em R$ com linhas (`MoneySummaryRow`: rótulo, valor, `strong`, `negative`) e aviso opcional | Dashboard (027) |
| **BarChart** | `make(points, primaryLabel, secondaryLabel, emptyText, showTable)`: barras de faturamento e lucro (CustomPainter, sem pacote), semântica por barra e tabela com os números dos pontos com movimento | Dashboard (027) |
| **RankingList** | `make(title, entries, emptyText, subtitle)`: posições com nome (sempre texto), detalhe e o número principal | Mais pedidos, mais bem avaliados e regiões (027) |
| **HealthRow** | `make(label, state, latencyMs, simulated, extra)`: serviço com a cor e o texto ("No ar", "Lento", "Usando plano B", "Fora do ar") | Status do servidor (027) |
| **BigActionButton** | `make(label, icon, tone, onPressed)`: botão grande para a rua (mínimo 64 de altura), tons primário, sucesso, atenção e perigo | Painel do entregador (028) |
| **DeliveryCard** | `make(title, lines, badges, actions, onTap)`: entrega disponível ou minha, com selos ("Designada pelo ADM") e ações | Painel do entregador (028) |
| **OutcomeSheet** | `make(title, options, hint)` e `confirmText(opção)`: opções na porta em botões grandes ("Cliente recebeu", "Cliente ausente", "Recusado") | Entrega do entregador (028) |
| **ChatBubble** | `make(body, time, mine, authorName, status, onRetry)`: mensagem como texto puro; "Enviando…" e "Não enviada" com "Tentar de novo" | Chat da entrega (029) |
| **ChatComposer** | `make(onSend, maxLength, disabledText)` e `counter(texto, máx)`: campo com contador N/250 e enviar; com `disabledText`, só o aviso | Chat da entrega (029) |
| **QuickReplies** | `make(replies, onSelected)`: respostas rápidas do entregador | Chat da entrega (029) |
| **Sons** (`AppSounds`, `SoundZone`, `SoundCatalog`) | Porta dos sons (012): `SoundZone(local)` na cena; os componentes tocam o seu tipo (`TapKind`); `context.withTapSound(tipo, ação)` para componentes novos; `SoundCatalog` liga cada animação ao seu som e aos marcos com som | Todas as telas (012) |
| **Transições** (`AppTransitions`, `AppPageTransitionsBuilder`, `ProductImage(heroTag:)`) | Trocas de tela da 013: o tema já aplica avançar/voltar; `fadeScale` e `sheetUp` para rotas próprias; `heroTag` faz a foto crescer até os Detalhes; tudo respeita "reduzir movimento" | Todas as telas (013) |

Ilustrações **BeanGlyph**, **BeanBagArt** (com o `BeanBagRegistry`) e **ProfileMugPainter** (`profile_mug`, 010): ver [ASSETS.md](ASSETS.md).

Primitiva **CoffeeArt** (`CoffeeArt(variant, rings)` e `CoffeeArt.forKey(key)`): o café visto de
cima, com anéis, da prévia 04. É o placeholder do `ProductImage` e a xícara do `PromoBanner`.

O Sample App (`packages/design_system/example`) mostra todas as variantes e estados
acima, nos dois temas, chamando as mesmas factories que o app usa.

### Animações de estado

As animações ficam em `lib/src/animations/<id>/` (Flutter puro, `CustomPainter`). Cada uma tem
um id (`StateAnimationId`) e uma linha do tempo de marcos em ms (`AnimationTimeline`); o widget
`StateAnimationView` toca uma vez e para no quadro final (só o loading fica em laço) e respeita o
"reduzir movimento" do aparelho. Os componentes pedem a animação pelo id ao
`StateAnimationRegistry`, então trocar um desenho não mexe em nenhuma tela. Tabela de ids, marcos
e o passo a passo da troca: [ASSETS.md](ASSETS.md). No Sample App, a página **Telas de estado**
mostra todas, com "Repetir", recuperação que dá certo ou falha e a volta da rede.

## 4. Como adicionar um componente

1. Crie `lib/src/components/meu_componente/` com os três arquivos.
2. No Component, leia cores só por `context.colors` e `context.sceneColors`, e tipografia por
   `AppTypography`. O desenho segue a prévia 04; se a prévia não mostra o componente, use os mesmos
   tokens.
3. Exporte os três arquivos em `lib/design_system.dart`.
4. Adicione uma seção no Sample App (`example/lib/pages/`).
5. Use na cena pela Factory — nunca montando a ViewModel do componente "na mão".

## 5. Ícones e imagens

- O DS usa os ícones do **Material Icons** (sem dependência extra), como a prévia 04.
- As fotos não são redistribuídas no repositório. Exporte-as do Figma para
  `assets/images/` com os nomes listados em `assets/images/README.md`. Enquanto
  não existirem, `ProductImage` desenha o café visto de cima (`CoffeeArt`), como na prévia 04.
