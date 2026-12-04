# Tasks: 013 — Transições entre telas (bônus, onda 8)

**Input**: [plan.md](plan.md), [research.md](research.md), [contracts/transitions.md](contracts/transitions.md).
Depende da 012 (sons e "Sons do app"). Opcional (FR-009).

- [X] T001 DS: `app_transitions.dart` (ids, durações, curvas, versões de reduzir movimento, `enabled`) e o `PageTransitionsBuilder` (entra pela direita, a anterior recua e escurece de leve)
- [X] T002 DS: `AppTheme` com `pageTransitionsTheme` (builder do DS em Android, web, Windows e macOS; Cupertino no iOS)
- [X] T003 Som `transition` (whoosh da prévia 04) no gerador da 012, abaixo do volume dos toques; `AppSounds.replaceRecentTap`
- [X] T004 App: `AppNavigator` com `sheet_up` (confirmações, folhas, diálogos do ADM) e `fade_scale` (`resetTo`); rotas sem som marcadas com `silent:`
- [X] T005 App: `TransitionSoundObserver` no `MaterialApp` (push, pop, replace; ignora as `silent:`); um som por ação
- [X] T006 [US2] `Hero` da foto do produto (card da Home e do catálogo → Detalhes), sem `Hero` com reduzir movimento
- [X] T007 [P] Testes: DS (durações ≤ 350 ms, reduzir movimento, builder) e app (observador toca uma vez, corta o toque recente, silêncio com "Sons do app" desligado; `enabled: false` não quebra nada)
- [X] T008 Docs: `docs/ASSETS.md` (tabela das transições e como trocar), `DESIGN_SYSTEM.md`, `ARQUITETURA.md`, README (bônus feito); suítes verdes
