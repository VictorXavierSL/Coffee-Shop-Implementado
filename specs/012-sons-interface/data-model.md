# Data Model — 012 (Sons)

Sem banco e sem API. Entidades do app e do Design System:

| Entidade | Onde | Campos |
|---|---|---|
| `SoundLocal` (enum) | DS | `conta`, `catalogo`, `carrinho`, `entrega`, `perfil`, `adm`, `entregador` |
| `TapKind` (enum) | DS | `primario`, `secundario`, `icone`, `adicionar`, `selecao`, `stepperMais`, `stepperMenos`, `aba`, `voltar`, `destrutivo` (o id usa `stepper_mais`/`stepper_menos`) |
| `SoundCue` | DS (`sound_catalog.dart`) | `id` (ex.: `server_down`), `animation` (`StateAnimationId` ou nulo), `volume` relativo, `marks` (nome do evento sonoro → nome do marco da `AnimationTimeline`) |
| `AppSounds` (porta) | DS | `tap(SoundLocal, TapKind)`, `cue(String id)`, `cueFinal(String id)` (reduzir movimento), `stop()` |
| Arquivo de som | `assets/sounds/<id>.wav` | mono, 22 050 Hz, 16 bits |
| Manifest | `assets/sounds/manifest.json` | por id: `durationMs`, `peakDb`, `events: [{name, ms}]`, `recipe`, `generatedBy` |
| Preferência | aparelho | `coffee.sounds_on` = `true`/`false` (padrão `true`) |

## Regras

- Id de toque: `tap_<local>_<tipo>`; falta o arquivo → mesmo tipo em `catalogo`; falta também → silêncio.
- Botão desativado não toca; no máximo 1 toque a cada 45 ms.
- Um som de tela por vez: o novo para o anterior.
- Preferência desligada ou app em segundo plano → `AppSounds` não toca nada.
