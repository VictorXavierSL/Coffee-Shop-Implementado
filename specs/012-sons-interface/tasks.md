# Tasks: 012 — Sons das telas de animação e dos botões (onda 8)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/sound-catalog.md](contracts/sound-catalog.md). Depende da 003 (linhas do tempo) e das telas
de todas as ondas. Sem mudança no servidor nem no contrato da API (1.6.0).

## Gerador e arquivos

- [X] T001 `packages/design_system/tool/sounds/synth.dart`: osciladores (seno, triângulo, serra, quadrado), ruído com biquad (passa-baixa/faixa/alta, varredura, degraus), saída passa-baixa 6 kHz + compressor, eco de Schroeder ~0,7 s, WAV mono 22 050 Hz 16 bits, semente fixa por id (R2)
- [X] T002 `tool/sounds/recipes.dart`: as 5 famílias e os 10 tipos da prévia 04, mais as famílias novas `adm` (colher no pires) e `entregador` (grãos mais fortes e curtos); os sons de tela da prévia (`server_down`, `coffee_spilled`, `cup_empty`, `payment_success`/`failure`, saídas, `no_internet`/`_return`, recuperações, `coffee_pass`, `coffee_steaming`) com `mark()` em cada evento (R3)
- [X] T003 [P] Receitas novas com os marcos da FR-014: `order_cancelled`, `account_review`, `account_blocked`, `delivery_at_door`, `search_bar_rise`, `notification_in` (R7)
- [X] T004 `tool/sounds/generate.dart`: gera os 70 toques e os sons de tela em `assets/sounds/` e o `manifest.json` (duração, pico, eventos); toques a ~30% do volume das telas; commitar os arquivos gerados

## Design System

- [X] T005 `lib/src/sound/`: `SoundLocal`, `TapKind`, porta `AppSounds` (`tap`, `cue`, `cueFinal`, `stop`) com `NoSounds` padrão, `SoundZone` (InheritedWidget, local + `AppSounds`) e `context.tapSound(kind)`; regra do arquivo ausente (mesmo tipo em `catalogo`, depois silêncio) e no máximo 1 toque a cada 45 ms
- [X] T006 `sound_catalog.dart`: `SoundCue` por `StateAnimationId` (+ `notification_in`, saídas e `search_bar_rise`) com a correspondência evento → marco
- [X] T007 Componentes tocam o seu tipo: `ActionButton` (primário, secundário/contorno, ícone, voltar, adicionar, destrutivo), chips e P/M/G (seleção), stepper (+/−), barra inferior e abas (aba), `TopBar` (voltar/ícone), `ShortcutRow` (secundário ou destrutivo), `AdminMenuTile`, `BigActionButton`, `DeliveryCard`, `QuickReplies`, `OutcomeSheet`; desativado não toca
- [X] T008 `StateAnimationView`, `PaymentResult`, `CoffeePass` e as animações da 016/017/030: `cue(id)` no mesmo frame em que o controller começa; reduzir movimento → `cueFinal(id)`; a barra da busca (031) toca `search_bar_rise`
- [X] T009 [P] Testes do DS: `test/sound/sync_test.dart` (FR-015 / 009 FR-006: manifest × `AnimationTimeline`, ±50 ms, faltando/sobrando; atraso proposital falha) e `catalog_test.dart` (todos os ids, durações, ataque ≥ 3 ms, toque mais baixo que tela); teste de widget: tipo certo por componente, desativado em silêncio, zona herdada

## App

- [X] T010 `audioplayers` no `pubspec.yaml` (exceção 2.3.0); `assets/sounds/` nos assets; `lib/app/sound/audioplayers_sounds.dart` (`AudioPool` dos toques, um player de tela por vez, `AudioContext` global: iOS ambient + mistura, Android sem foco; para no segundo plano; erro de arquivo vira silêncio, FR-009)
- [X] T011 `lib/app/sound/sound_preference.dart`: "Sons do app" (cofre no celular, `localStorage` na web por `dart:js_interop`), ligada por padrão; `AppDependencies` cria o `AppSounds` respeitando a preferência
- [X] T012 `SoundZone(local)` nas Factories de todas as cenas, pela tabela da FR-012 (conta, catálogo, carrinho, entrega, perfil, adm, entregador); folhas, diálogos e inter telas herdam a zona de quem abriu
- [X] T013 [US3] Perfil (010): atalho "Sons do app" com o interruptor; aviso curto da 020 toca `notification_in`
- [X] T014 [P] Testes do app: preferência (desligada → nada toca; sobrevive ao recarregar), zona por cena, ViewModel do perfil
- [X] T015 Docs: `docs/CREDITOS.md` (seção Sons: gerados pelo projeto a partir da prévia 04, CC0), `docs/ASSETS.md` (catálogo de sons, como trocar e regerar), `ARQUITETURA.md`, `DESIGN_SYSTEM.md`, README; suítes verdes

## Notas da implementação (2026-12-04)

- Os arquivos ficaram em `packages/design_system/assets/sounds/` (no pacote do DS, junto das animações),
  e não em `assets/sounds/` da raiz: o teste de sincronia do DS lê o `manifest.json` direto. O app toca
  pelo caminho `packages/design_system/assets/sounds/<id>.wav`.
- Os nomes dos eventos do manifest são os próprios nomes dos marcos da `AnimationTimeline`; o
  `SoundCatalog` traz a lista dos marcos que têm som (terceira fonte, para o teste achar som faltando ou
  sobrando).
- Os marcos de `order_cancelled`, `account_review` e `account_blocked` seguem as linhas do tempo já
  implementadas na 017 e na 030 (um pouco diferentes da tabela da FR-014, que o plano podia ajustar);
  som e animação mudam juntos.
- O café passando das recuperações já está dentro do som de cada recuperação; o `CoffeePass` não toca
  som próprio (evita som dobrado).
- Cenas abertas por mais de um caminho (`card_form`, `address_form`, `legal_document`, `order_chat`)
  ficam sem `SoundZone` e herdam o último local tocado.
- Android: o modo silencioso não é lido (exigiria permissão extra); o volume segue o do sistema.
- Web (2026-12-04, achado no teste do dono no iPhone): `lib/app/sound/web_audio_sounds.dart` toca pelo
  Web Audio, liberado no primeiro toque; carga gradual depois desse toque (só com "Sons do app"
  ligado). `main.dart` escolhe a implementação por import condicional (`app_sounds_factory.dart` fora
  da web).
