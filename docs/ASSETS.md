# Animações de estado — ids, marcos e como trocar

As telas de estado (spec 003) desenham as animações em **Flutter puro** (`CustomPainter`),
redesenhadas a partir do **SVG e dos `@keyframes` da prévia `/visual-nao-implementado-04`**, o padrão
visual do projeto (constitution 2.0.0), com as mesmas coordenadas (`StateDrawing.viewBox`) e as
cores dos tokens (`context.colors` e `context.sceneColors`).
Cada animação tem um **id** e uma **linha do tempo única** (marcos em ms), definida em
`packages/design_system/lib/src/animations/state_animation_id.dart`. A animação calcula os seus
movimentos a partir desses marcos, e o som da spec 012 (onda 8) vai ler os mesmos marcos.

As telas tocam a animação **uma vez** e param no quadro final; só o loading fica em laço. Com
"reduzir movimento" ligado no aparelho, aparece direto o quadro final.

| Id | Arquivo (`packages/design_system/lib/src/animations/`) | Duração | Marcos (ms) | Quadro estático | Onde é usada |
|---|---|---|---|---|---|
| `coffee_steaming` | `coffee_steaming/coffee_steaming.dart` | 2800, laço | appears 0 · loop_end 2800 | xícara com vapor | loading (entrada, login, carregamentos) |
| `coffee_spilled` | `coffee_spilled/coffee_spilled.dart` | 2592 | fall_starts 0 · cup_hits 1152 · cup_tips 1440 · drops_fly 1620 · spill_starts 1728 · puddle_full 2592 | xícara tombada e a poça | algo deu errado |
| `coffee_spilled_recover` | `coffee_spilled_recover/…` | 2900 | coffee_back 0 · puddle_gone 500 · cup_upright 1000 · pass_starts 1000 · revealed 2900 | xícara de pé | "Tentar novamente" deu certo |
| `coffee_spilled_retry_fail` | `coffee_spilled_retry_fail/…` | 1600 | rising 0 · cup_upright 560 · wobble_1 800 · wobble_2 992 · tips_spills 1200 · falls_again 1600 | xícara tombada | "Tentar novamente" falhou |
| `cup_empty` | `cup_empty/cup_empty.dart` | estática | spoon_1 0 · spoon_2 260 | xícara vazia com a colher | não encontrado, indisponível |
| `cup_empty_recover` | `cup_empty_recover/…` | 2800 | fill_starts 0 · cup_full 900 · pass_starts 900 · revealed 2800 | xícara cheia | "Voltar ao cardápio" |
| `server_down` | `server_down/server_down.dart` | 2400 | fall_starts 0 · cup_hits 1000 · flicker_1…6 1350/1460/1540/1710/1780/1970 · sign_off 2010 · fizz_end 2400 | letreiro apagado, xícara no chão | servidor fora do ar |
| `server_down_recover` | `server_down_recover/…` | 3200 | cup_rises 0 · cup_back 700 · flicker_1…3 750/850/920 · sign_on 1000 · pass_starts 1300 · revealed 3200 | letreiro aceso | "Tentar novamente" deu certo |
| `server_down_retry_fail` | `server_down_retry_fail/…` | 900 | try_1 300 · try_2 400 · zap_1…3 600/700/760 · sign_off 900 | letreiro apagado | "Tentar novamente" falhou |
| `no_internet` | `no_internet/no_internet.dart` | 2200 | appears 0 · arc_1_out 1000 · arc_2_out 1600 · arc_3_out 2200 | Wi-Fi de vapor apagado | sem internet |
| `no_internet_return` | `no_internet_return/…` | 3150 | arc_1_in 0 · arc_2_in 200 · arc_3_in 400 · wifi_full 900 · pass_starts 1250 · revealed 3150 | Wi-Fi completo | a rede voltou |
| `payment_success` | `payment_success/payment_success.dart` | 2300 | fill_starts 0 · screen_full 1500 · check_starts 1750 · check_done 2300 | tela de café com o "certo" de leite | pagamento aprovado |
| `payment_failure` | `payment_failure/payment_failure.dart` | 2300 | smoke_starts 0 · screen_full 1500 · x_stroke_1 1750 · x_stroke_2 1950 · x_done 2300 | fumaça vermelha com o X | recusado, estornado |
| `coffee_pass` | `coffee_pass/coffee_pass.dart` | 1900 | pass_starts 0 · covered 950 · revealed 1900 | — | café passando (recuperações e volta da rede) |
| `delivery_at_door` | `delivery_at_door/delivery_at_door.dart` | 1900 | pass_starts 0 · horn_1 750 · horn_2 950 · revealed 1900 | buzina (onda 8) | "Seu café está na porta!": café passando com a motinha (016) |
| `account_review` | `account_review/account_review.dart` | 1800 | appears 0 · key_touches 400 · turn_1 1000 · turn_2 1600 · key_in 1800 | chave girando (onda 8) | "Seu perfil está em análise": café de rosto neutro com a chave dando duas voltas (030) |
| `account_review_retry` | `account_review/account_review.dart` | 600 | turn_starts 0 · turn_ends 600 | uma volta da chave (onda 8) | "Tentar de novo" sem sucesso na análise: só mais uma volta (030) |
| `account_blocked` | `account_blocked/account_blocked.dart` | 1400 | appears 0 · sad_face 300 · bars_start 500 · bars_down 1300 · slam 1400 | grade batendo (onda 8) | "Seu perfil foi bloqueado": café triste atrás das grades (030) |
| `order_cancelled` | `order_cancelled/order_cancelled.dart` | 2000 | appears 0 · tips 600 · spill_starts 900 · puddle_full 1800 · message 2000 | som triste (onda 8) | "Pedido cancelado com sucesso.": xícara triste tomba e derrama (017) |
| saída do pagamento | `paymentExitTimeline` em `state_animation_id.dart` | 800 | exit_starts 0 · destination 800 | — | botões do resultado do pagamento |
| `search_bar_rise` | só a linha do tempo, em `state_animation_id.dart`; a transição fica no app (`lib/app/transitions/search_bar_rise_route.dart`) | 380 | lift 0 · arrive 380 · keyboard 380 | — | a barra de busca da Home sobe ao topo (031). **Exceção à 013**: esta troca de tela não usa as transições comuns. Não é tela de estado (`isNavigation`), por isso não tem desenho no registro |

O café passando das recuperações começa no marco `pass_starts` e dura sempre 1900 ms. Ele é
tocado por cima de tudo (`CoffeePassTransition`). Quando a tela está coberta (`covered`), a
cena troca o conteúdo por baixo (`onRecovered`), e a borda de trás revela o destino.

Reservados para as próximas ondas, usando a mesma base: `account_review` e `account_blocked` (030).

## Ilustrações do catálogo (onda 3, 006)

Ficam em `packages/design_system/lib/src/illustrations/`, também em Flutter puro, a partir da
prévia 04:

| Ilustração | Arquivo | Chaves | Onde aparece |
|---|---|---|---|
| Grão da escala (`BeanGlyph`) | `bean_glyph.dart` | cheio, meio, vazio | índices de amargor, doçura, acidez e corpo nos detalhes |
| Saco de grãos (`BeanBagArt`) | `bean_bag_art.dart` | `bag_classic` (padrão), `bag_light`, `bag_dark` | cartão "GRÃO" dos detalhes |

O servidor manda a chave do saco no campo `bean.illustration`; chave desconhecida usa o padrão.

## Ilustração do perfil (onda 6, 010)

| Ilustração | Arquivo | Onde aparece |
|---|---|---|
| `profile_mug` — caneca vista de cima (`ProfileMugPainter`) | `illustrations/profile_mug_painter.dart` | Perfil e Editar perfil: a foto (ou as iniciais) fica na superfície do café, recortada em círculo pelo centro |

Para trocar a caneca, troque só o painter (borda, alça, anel de crema); o `ProfileMugComponent`
usa `ProfileMugPainter.surfaceRect` para saber onde fica a foto.
Para trocar ou acrescentar um saco: `BeanBagRegistry.register('bag_novo', BeanBagStyle(...))`,
sem mexer nas telas.

## Sons (onda 8, 012)

Gerados pelo projeto a partir da prévia 04 (créditos em [CREDITOS.md](CREDITOS.md)). Ficam em
`packages/design_system/assets/sounds/`, com o `manifest.json` (duração, pico e os **eventos** de cada
som, usados no teste de sincronia).

| Grupo | Ids | Observação |
|---|---|---|
| Toques | `tap_<local>_<tipo>` — locais `conta`, `catalogo`, `carrinho`, `entrega`, `perfil`, `adm`, `entregador`; tipos `primario`, `secundario`, `icone`, `adicionar`, `selecao`, `stepper_mais`, `stepper_menos`, `aba`, `voltar`, `destrutivo` | ~30% do volume das telas; botão desativado não toca; falta o arquivo → mesmo tipo em `catalogo` → silêncio |
| Telas | os mesmos ids das animações (`server_down`, `coffee_spilled`, `payment_success`…), mais `payment_exit_success`, `payment_exit_failure`, `notification_in` e `transition` (013) | começam no mesmo frame da animação; cada evento a ±50 ms do marco (FR-014) |

**Como trocar um som**: substitua `packages/design_system/assets/sounds/<id>.wav` (mesmo id, WAV) e
anote o crédito. Se o som novo tiver eventos em outros instantes, ajuste os `mark()` da receita ou o
`manifest.json`; o teste `packages/design_system/test/sound/sync_test.dart` acusa a diferença.

**Como regerar todos**: `cd packages/design_system && dart run tool/sounds/generate.dart`. Mudar um
marco de uma animação: mude a `AnimationTimeline` e o `mark()` da receita juntos, regere e rode o teste.

## Transições entre telas (onda 8, 013, bônus)

Todas definidas em `packages/design_system/lib/src/transitions/app_transitions.dart`. O som é o
`transition` (whoosh da prévia 04, abaixo do volume dos toques), tocado pelo
`TransitionSoundObserver` do app.

| Id | Movimento | Duração | Reduzir movimento | Som |
|---|---|---|---|---|
| `push` / `pop` | entra pela direita; a anterior recua e escurece de leve (iOS: Cupertino, com o gesto) | 300 ms | esmaecer | `transition` |
| `tab_fade` | esmaecer cruzado do conteúdo das abas; barra fixa | 220 ms | direto | nenhum |
| `sheet_up` | confirmações sobem de baixo; o fundo escurece | 300 ms | esmaecer | `transition` |
| `fade_scale` | esmaecer com leve aproximação (Login → Home, Sair) | 300 ms | esmaecer | nenhum |
| `product_hero` | a foto do card (Home e catálogo) cresce até a foto dos Detalhes | 300 ms | sem `Hero` | `transition` |

Rotas com som próprio (resultado do pagamento, barra da busca) ficam marcadas com `silent:` e não
tocam `transition`. **Como trocar**: mude o builder ou a duração no `app_transitions.dart` (o teste
`test/transitions/app_transitions_test.dart` limita a 350 ms). **Como desligar** (bônus):
`AppTransitions.enabled = false` volta à navegação padrão do Flutter.

## Como trocar uma animação

Nenhuma tela muda: as telas pedem a animação **pelo id** ao `StateAnimationRegistry`.

1. Escreva o novo desenho como um `StateAnimationBuilder`, isto é, uma função
   `(BuildContext context, double ms) → Widget` que desenha o quadro do instante `ms`.
2. Registre o desenho no início do app (ex.: em `main.dart`, antes do `runApp`):
   ```dart
   StateAnimationRegistry.instance.register(
     StateAnimationId.coffeeSpilled,
     (context, ms) => MeuDesenho(ms: ms),
     staticBuilder: (context) => const MinhaIlustracaoParada(), // opcional
   );
   ```
3. Mantenha os **marcos**: se o novo desenho precisar de outros tempos, mude a linha do tempo em
   `state_animation_id.dart` (e a tabela da 012 FR-014), porque o som usa os mesmos marcos.
4. Rode `cd packages/design_system && flutter test`, que confere os marcos e a troca pelo registro.

**Arquivo de animação profissional (futuro):** o builder pode tocar um arquivo (Lottie, Rive,
vídeo) indo até o quadro de `ms`, desde que o pacote seja aprovado pela constitution
(princípio X). As telas e os testes das cenas continuam iguais.

**Se faltar ou quebrar:** sem desenho registrado, o registro mostra a ilustração parada do id
(o quadro final); sem ela, um ícone do Material com o mesmo texto da tela.
