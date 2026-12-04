# Research — 012 (Sons)

## R1 — Origem dos arquivos (D-1)

- **Decision**: renderizar as receitas da prévia 04 em WAV por um gerador Dart do projeto
  (`packages/design_system/tool/sounds/generate.dart`), com semente fixa por id (o mesmo arquivo a cada
  execução). Licença: criação própria, CC0.
- **Rationale**: a prévia 04 é o padrão do som (constitution 2.0.0); o dono já ouviu e aprovou esses
  timbres; sem curadoria manual de ~93 arquivos; regerar depois de mudar um marco é um comando.
- **Alternatives**: Freesound/Pixabay/Kenney CC0 (lento, timbre diferente da prévia, créditos um a um).

## R2 — Síntese offline (o que copiar da prévia)

- Osciladores seno, triângulo, dente de serra e quadrado com ataque linear e queda exponencial;
  ruído filtrado (biquad passa-baixa, passa-faixa e passa-alta) com varredura de frequência e
  "degraus" de volume.
- Cadeia de saída igual à da prévia: passa-baixa 6 kHz (Q 0,5) → compressor (−22 dB, 3:1, 5 ms,
  250 ms). O eco da prévia é uma convolução com 0,7 s de ruído escurecendo; offline isso custa caro em
  Dart puro, então o gerador usa uma **reverberação de Schroeder** (4 pentes + 2 passa-tudo) ajustada
  para ~0,7 s, mandando a mesma proporção (`send`) que a prévia.
- WAV mono, 22 050 Hz, 16 bits, normalizado para pico de −3 dBFS nas telas; toques a ~30% (−10,5 dB)
  das telas (FR e Assumptions da spec).

## R3 — Eventos para o teste (independentes da animação)

- Cada receita chama `mark(nome, t)` como na prévia (`REC`); o gerador grava em `manifest.json` a lista
  `[{name, ms}]` por som. A animação tem os seus marcos na `AnimationTimeline` (DS). O teste de
  sincronia casa os dois por nome com uma tabela de correspondência em `sound_catalog.dart` e confere
  ±50 ms (FR-015). Os dois lados são escritos à mão em lugares diferentes; mudar um só faz o teste falhar.

## R4 — Pacote (D-2) e comportamento no aparelho

- `audioplayers`: `AudioPool` para os toques (vários ao mesmo tempo, sem acumular: no máximo 1 toque a
  cada 45 ms, como a prévia); um `AudioPlayer` por som de tela, parado quando outro começa (edge case).
- `AudioContext` global: iOS categoria `ambient` (respeita o silencioso e mistura com outra música);
  Android `usageType: assistanceSonification`, `audioFocus: none` (não interrompe outra música).
  Android não expõe o modo silencioso ao app sem permissão extra; ali o volume segue o do sistema.
- `AppLifecycleState.paused` para tudo (edge case "segundo plano").

## R5 — Onde está cada botão

- `SoundZone(local)` (InheritedWidget) envolve a View na Factory de cada cena; folhas e diálogos herdam
  a zona de quem os abriu (o `context` do Coordinator é o da rota; o `AppNavigator` repassa a zona da
  rota que abriu). Sem zona → `catalogo` (regra de arquivo ausente da FR-012).

## R6 — Preferência "Sons do app"

- Celular: `flutter_secure_storage` (já aprovado, 2.1.0), chave `coffee.sounds_on`. Web: `localStorage`
  por `dart:js_interop` (sem pacote; não é dado sensível). Ligada por padrão.

## R7 — Marcos das telas sem receita na prévia

- `order_cancelled`, `account_review`, `account_blocked`, `delivery_at_door`, `search_bar_rise` e
  `notification_in`: receitas novas no estilo da prévia, com os marcos da FR-014 (tabela na spec).
