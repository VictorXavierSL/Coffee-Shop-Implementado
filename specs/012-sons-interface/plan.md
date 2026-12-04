# Implementation Plan: Sons das telas de animação e dos botões — onda 8

**Branch**: `dev` (diretório `specs/012-sons-interface`) | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Escopo**: primeira spec da onda 8 (`specs/ONDAS.md`), mais o **teste de sincronia som × animação**
(009 FR-006), que ficou na onda 8 quando a esteira foi para a onda 9 (decisão do dono, 2026-12-04).
A 013 (transições, bônus) é planejada depois e só acrescenta o som de transição (`whoosh`).
Não há rota nova no servidor: o contrato da API continua **1.6.0**.

## Summary

- **Origem dos sons (decisão do dono, 2026-12-04, D-1)**: os arquivos são **gerados pelo projeto** a
  partir das receitas da prévia 04 (`.claude/skills/visual-nao-implementado-04/index.html`, mesa de
  sons), por um script Dart em `packages/design_system/tool/sounds/`. Sem download de terceiros:
  criação própria, CC0, creditada em `docs/CREDITOS.md`. A FR-004 da spec foi ajustada.
- **Pacote de áudio (D-2)**: **`audioplayers`** (MIT), só no app, atrás da interface `AppSounds` do
  Design System (o DS não depende do pacote). Justificativa na seção "Exceção ao princípio X".
- **Catálogo**: 7 locais × 10 tipos = **70 sons de toque** (`tap_<local>_<tipo>`) e **~22 sons de
  tela** (um por animação da 003/016/017/030/031 e as recuperações), mais `notification_in`. WAV mono
  22,05 kHz 16 bits em `assets/sounds/`, com `assets/sounds/manifest.json` (duração, volume e os
  **instantes de cada evento sonoro**, gravados pelo gerador).
- **Onde está o botão**: o widget `SoundZone(local)` do DS envolve cada cena (pela Factory); os
  botões do DS (`ActionButton`, chips, stepper, barra de abas, `TopBar`, `BigActionButton`, `ShortcutRow`,
  `AdminMenuTile`…) tocam `tap(kind)` no `SoundZone` mais próximo. Sem zona → `catalogo`.
- **Telas de animação**: o `StateAnimationView` (003) pede `cue(id)` no **mesmo frame** em que o
  `AnimationController` começa; os marcos da `AnimationTimeline` são a fonte única (FR-014).
- **Preferência "Sons do app"** (FR-007): no perfil (010), ligada por padrão; guardada no
  `flutter_secure_storage` no celular e no `localStorage` na web (por `dart:js_interop`, sem pacote).
- **Sincronia (FR-015, 009 FR-006)**: teste que lê, de forma independente, os marcos da animação
  (`AnimationTimeline`) e os eventos gravados no `manifest.json` pelo gerador, e falha acima de ±50 ms,
  com som faltando ou sobrando; mais um teste com relógio falso de que o som começa no mesmo frame da
  animação. Um atraso proposital faz o teste falhar (SC-008).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (máquinas com 3.50.1).
**Primary Dependencies**: `audioplayers` (app). Gerador: só Dart puro (`dart:io`, `dart:math`, `dart:typed_data`).
**Storage**: preferência no aparelho (`flutter_secure_storage` / `localStorage`); arquivos em `assets/sounds/`.
**Testing**: `flutter test` (DS e app): sincronia, catálogo completo, regra de arquivo ausente,
preferência, desativado sem som, toques rápidos sem acumular.
**Target Platform**: web (principal), Android, iOS.
**Performance Goals**: toque < 0,3 s (+ cauda ≤ 0,5 s); tela ≤ 3,2 s (as recuperações com o café
passando chegam a 3,2 s, previstas na FR-014); som começa em até 50 ms do início da animação.
**Constraints**: sem estalo (ataque ≥ 3 ms), sem agudo estridente (passa-baixa ~6 kHz), compressão
leve, eco curto; toque em ~30% do volume das telas.
**Scale/Scope**: ~93 arquivos, ~4 MB no total.

## Constitution Check

| Princípio | Situação |
|---|---|
| I–II (camadas e MVVM) | OK. Tocar som é do DS (porta `AppSounds`) e do app (implementação); ViewModels não tocam som. A preferência é lida pela cena do perfil pelo `Server`. |
| III (prévia 04) | OK. Os sons **são** as receitas da prévia 04 (constitution 2.0.0: a prévia é o padrão do som). |
| IV (componentes do DS) | OK. `SoundZone`, `AppSounds`, `TapKind` e `SoundLocal` no DS; cada componente declara o seu tipo. |
| V–VI (servidor e contrato) | OK. Nada muda no servidor; contrato 1.6.0. |
| VII (simulações) | Não se aplica. |
| VIII (segurança) | OK. Nenhum dado pessoal; sem rede. |
| IX (testes) | OK. Teste de sincronia, de catálogo e da preferência. |
| X (dependências) | **Exceção nova (emenda 2.3.0)**: `audioplayers`. Ver abaixo. |
| Portão de texto | Não há texto de fora nesta spec. |
| README | Seção "Sons", créditos, como trocar um som e regerar. |

### Exceção ao princípio X (FR-011) — `audioplayers`

- **Por quê**: o Flutter não toca áudio sem plugin; na web daria com `dart:js_interop` + WebAudio,
  mas no Android e no iOS é preciso um plugin nativo.
- **Por que este**: MIT e gratuito; web, Android e iOS no mesmo código; toca sons curtos em paralelo
  (`AudioPool`) com baixa espera; `AudioContext` deixa o iPhone respeitar a chave do silencioso
  (categoria *ambient*) e não interromper outra música (Android sem *audio focus*, iOS
  `mixWithOthers`), que é a FR-008.
- **Alternativas**: `just_audio` + `audio_session` (dois pacotes, feitos para música longa);
  `flutter_soloud` (motor em C++, web mais nova, build pesado).
- **Limite**: só no app (`lib/app/sound/`), atrás de `AppSounds`; o DS e as cenas não importam o pacote.

## Project Structure

```text
packages/design_system/
  lib/src/sound/app_sounds.dart          # porta AppSounds, SoundLocal, TapKind, SoundCue, NoSounds
  lib/src/sound/sound_zone.dart          # SoundZone (InheritedWidget) + extensão context.tapSound(kind)
  lib/src/sound/sound_catalog.dart       # ids dos sons, volume relativo, cue por StateAnimationId
  tool/sounds/generate.dart              # gera assets/sounds/*.wav e manifest.json (receitas da prévia 04)
  tool/sounds/synth.dart                 # osc, ruído filtrado, eco curto, compressor, WAV
  tool/sounds/recipes.dart               # famílias × tipos e as telas (com os marcos)
  test/sound/sync_test.dart              # FR-015 / 009 FR-006
  test/sound/catalog_test.dart
assets/sounds/                           # gerados (commitados) + manifest.json
lib/app/sound/
  audioplayers_sounds.dart               # AppSounds com audioplayers
  sound_preference.dart                  # "Sons do app" (cofre no celular, localStorage na web)
lib/scenes/*/..._factory.dart            # cada Factory envolve a View em SoundZone(local)
docs/CREDITOS.md, docs/ASSETS.md, README
```

## Notas e divergências

- **FR-004 ajustada** (D-1): "bases gratuitas" → "gerados pelo projeto a partir da prévia 04 (CC0)".
  Trocar por um arquivo de base gratuita continua possível (mesmo id, crédito no `CREDITOS.md`).
- A prévia 04 tem 5 locais; a spec tem 7. As famílias `adm` (colher no pires, discreta) e `entregador`
  (grãos mais fortes e curtos) ganham receita nova no mesmo estilo.
- Sons sem receita na prévia (`order_cancelled`, `account_review`, `account_blocked`,
  `delivery_at_door`, `search_bar_rise`, `notification_in`) ganham receita nova, com os marcos da FR-014.
- Com a 013 ainda não feita, botões que trocam de tela tocam o som de toque do seu tipo (edge case
  da spec); a 013 troca pelo de transição.
- "Reduzir movimento": a imagem estática toca só o som final, curto (o último evento do manifest).
- O teste de sincronia roda com `flutter test` agora (onda 8); na onda 9 ele entra na esteira (009).

## Decidido com o dono (2026-12-04)

- **D-1**: sons gerados das receitas da prévia 04 (criação própria, CC0), não baixados.
- **D-2**: pacote `audioplayers`.
