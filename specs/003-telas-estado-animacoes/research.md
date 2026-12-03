# Research — 003 Telas de Estado e Animações Substituíveis (onda 1)

Escopo da onda 1: as telas e animações de estado da 003 que não dependem de spec mais tarde.
`delivery_at_door` (016), `order_cancelled` (017) e `account_review`/`account_blocked` (030)
entram nas ondas 5 e 7 (regra 3 das ondas), usando a mesma base criada aqui.

Decisões do dono (2026-12-02): animações em **Flutter puro** (sem pacote), **usando como
referência o visual testado na prévia `/visual-nao-implementado-04`** (formas, movimentos,
ondas e tempos), adaptado às exigências do projeto (tokens, temas claro/escuro, Factory,
Sample App, substituível).

## A1. Técnica das animações

- **Decision**: cada animação é um widget próprio com `AnimationController` + `CustomPainter`,
  em `packages/design_system/lib/src/animations/<id>/`, desenhada a partir da prévia 04 (as
  `@keyframes` de lá viram curvas e intervalos: `cupDrop`/`fall` → `server_down`;
  `fall`/`spillGrow`/`dropFly` → `coffee_spilled`; `steam` → `coffee_steaming`; `fillUp`/`draw`
  → `payment_success`; `smoke` → `payment_failure`; `arcOut`/`arcIn` → `no_internet`;
  `passUp`/`slosh`/`drip` → `coffee_pass`; `signOn`/`cupUp`/`cupBack` → `server_down_recover`;
  `signFail`/`zap` → `server_down_retry_fail`; `spillBack` → `coffee_spilled_recover`;
  `spillFail`/`cupRetryFail` → `coffee_spilled_retry_fail`; `cupFill` → `cup_empty_recover`).
- **Rationale**: sem dependência (princípio X); controle exato dos marcos em ms, que a 012 vai
  usar no teste de sincronia; cores vindas dos tokens (a prévia usava hexadecimais — no app
  viram `context.colors.<papel>`, princípio III).
- **Alternatives**: Lottie/Rive (exigem arquivos feitos em ferramenta externa — rejeitado pelo
  dono); GIF/vídeo (sem tema escuro, sem marcos).

## A2. Linha do tempo única (marcos)

- **Decision**: cada animação declara um `AnimationTimeline` constante (duração total + marcos
  `{nome, ms}`) igual à tabela da 012 FR-014. Os intervalos (`Interval`) da animação são
  calculados **a partir** desses marcos, nunca escritos à parte. Na onda 8, o som lê os mesmos
  marcos (regra 5 das ondas).
- Durações de referência (012 FR-014): `server_down` 2400; `coffee_spilled` 2592;
  `payment_success` 2300 (cheia em 1500, "certo" de 1750 a 2300); `payment_failure` 2300;
  saída do resultado 800; `no_internet` perda 2200, volta 3150; `server_down_recover` 3200;
  `server_down_retry_fail` 900; `coffee_spilled_recover` 2900; `coffee_spilled_retry_fail`
  1600; `cup_empty_recover` 2800; `coffee_pass` 1900; `coffee_steaming` laço de 2800.
- Telas de estado tocam **uma vez** e param no quadro final; só `coffee_steaming` fica em laço.

## A3. Registro e troca (FR-004, US5, SC-002)

- **Decision**: `StateAnimationId` (enum com os identificadores) e `StateAnimationRegistry`
  (mapa `id → builder`) no Design System. Componentes e cenas pedem a animação **pelo id**;
  trocar uma animação = trocar o arquivo/builder registrado para aquele id, com **0 arquivos de
  cena** alterados. `docs/ASSETS.md` lista cada id, arquivo, marcos, versão estática e como
  trocar (inclusive por um arquivo de animação profissional no futuro).
- Faltou/quebrou a animação (edge case): o registro devolve a **ilustração estática** daquele
  id (o quadro final), e, se ela também faltar, um ícone do Material com o mesmo texto.

## A4. Reduzir movimento (FR-006)

- **Decision**: se `MediaQuery.disableAnimationsOf(context)` for verdadeiro, cada animação
  mostra o **quadro final estático** (e o café passando vira troca direta de tela), com o mesmo
  texto. A ideia de um ajuste próprio de "Reduzir animações" continua fora do escopo
  (`specs/ONDAS.md`).

## A5. Componentes do Design System

- **Decision**: estender o `StateView` existente:
  - `StateViewKind`: `loading`, `empty`, `error`, `notFound`, `unavailable`, `serverDown`,
    `noInternet` (o `empty` atual continua);
  - `StateViewViewModel` ganha `animationId`, `secondaryAction` e `compact` (loading compacto);
  - `StateViewFactory`: uma variante por tipo (textos vêm da ViewModel da cena — FR-007).
  - Novo componente **`PaymentResultView`** (ViewModel + Factory + Component) para tela
    inteira: `approved`, `declined`, `refunded`, com os dois botões da FR-001b, e a saída
    contínua (`onExit` dispara a passagem e só então navega).
  - Novo componente **`CoffeePassTransition`**: a passagem do café (frente e borda de trás
    onduladas com gotas) que cobre a tela atual e revela o destino; usado na saída do pagamento,
    na volta da internet e nas recuperações (só nessas telas — não é a transição do app, 013).
- Todos aparecem no Sample App (`packages/design_system/example`), com um botão para
  repetir a animação e alternar claro/escuro.

## A6. Recuperação animada (003 sessão 2026-12-02; usada pela 004 FR-014)

- **Decision**: as telas `serverDown`, `error` (`coffee_spilled`) e `unavailable`
  (`cup_empty`) recebem do ViewModel da cena um `Future<bool> Function() onRetry`. O componente
  toca a animação de recuperação; se o futuro der `true`, toca a recuperação + café passando e
  chama `onRecovered`; se `false`, toca a de falha e fica na mesma tela. Toques durante a
  animação são ignorados.

## A7. Testes

- **Decision**: testes de widget no Design System (`packages/design_system/test/`):
  cada id do registro constrói sem erro nos dois temas; quadro final correto com reduzir
  movimento; marcos ordenados e dentro da duração; o resultado do pagamento não avança sozinho;
  toques repetidos ignorados durante a animação; animação ausente → estática. Golden tests
  ficam de fora (frágeis entre máquinas).
