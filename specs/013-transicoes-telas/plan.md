# Implementation Plan: Transições entre telas (bônus) — onda 8

**Branch**: `dev` (diretório `specs/013-transicoes-telas`) | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Escopo**: segunda spec da onda 8, **opcional** (FR-009). Depende da 012 (sons, "Sons do app").
Sem servidor e sem contrato novo. Nenhum pacote novo (só animação do Flutter, princípio X).

## Summary

- **Um lugar só (FR-007)**: `packages/design_system/lib/src/transitions/app_transitions.dart` com os
  ids `push`, `pop`, `tab_fade`, `sheet_up`, `fade_scale` e `product_hero`, duração (300 ms, a mesma do som, 012 FR-014; 220 ms no
  `tab_fade`, que já existe da onda 3) e a versão de "reduzir movimento" (esmaecer de 120 ms ou nada).
- **Avançar e voltar (US1, FR-003)**: um `PageTransitionsBuilder` do DS (entra pela direita, a anterior
  recua ~25% com leve escurecer) no `pageTransitionsTheme` do `AppTheme` para Android, web, Windows e
  macOS; no **iOS** fica o `CupertinoPageTransitionsBuilder`, que já faz o mesmo movimento e mantém o
  gesto de voltar acompanhando o dedo. O Android mantém o voltar preditivo do sistema.
  O `AppNavigator` continua com `MaterialPageRoute`: nenhuma tela muda (FR-009).
- **Popups e janelas (`sheet_up`)**: `AppNavigator.confirm`, as folhas (`showModalBottomSheet`) e os
  diálogos do ADM passam por `AppTransitions.sheet` (sobe de baixo, fundo escurece).
- **Login/Launch → Home (`fade_scale`)**: `AppNavigator.resetTo` usa esmaecer com leve aproximação.
- **Produto → Detalhes (`product_hero`)**: `Hero` com a tag `product-<id>` na foto do card da Home e
  na foto dos Detalhes.
- **Som (US3, FR-005)**: `NavigatorObserver` do app (`TransitionSoundObserver`) toca `transition`
  (o `whoosh` da prévia 04, gerado pelo mesmo script da 012, ~300 ms, abaixo do volume dos toques) em
  `didPush`/`didPop`/`didReplace`, menos nas rotas marcadas como sem som (abas, Login→Home, loading de
  tela inteira, passagens do café). **Um som por ação**: se um toque tocou há menos de 120 ms, o
  `AppSounds` corta esse toque e toca só o de transição (`AppSounds.replaceRecentTap`).
- **Exceções que não mudam**: resultado do pagamento, sem internet, "tentar novamente" (café passando,
  003), barra da busca (031), `delivery_at_door` (016), carrinho lateral (007), troca de abas (onda 3).

## Constitution Check

| Princípio | Situação |
|---|---|
| I–IV | OK. Transições no DS (`AppTransitions`, builder) e o observador no app; as cenas não mudam. |
| III (prévia 04) | OK. Movimentos e o `whoosh` da prévia (grupo 7). |
| V–VIII | Não se aplicam (sem servidor nem dados). |
| IX | OK. Testes de duração (≤ 350 ms), reduzir movimento, um som por ação, observador. |
| X | OK. Nenhum pacote novo (o som usa o `audioplayers` da 012). |

## Project Structure

```text
packages/design_system/lib/src/transitions/app_transitions.dart   # ids, durações, builders, reduzir movimento
packages/design_system/lib/src/foundations/app_theme.dart         # pageTransitionsTheme
packages/design_system/tool/sounds/recipes.dart                   # + "transition" (whoosh)
lib/app/app_navigator.dart                                        # sheet_up e fade_scale
lib/app/sound/transition_sound_observer.dart
lib/scenes/home/…, product_detail/…                               # Hero da foto
```

## Notas

- FR-006 ("base gratuita") segue a decisão D-1 da 012: o som é gerado pelo projeto (CC0).
- Por ser bônus, `AppTransitions.enabled` (padrão `true`) desliga tudo de uma vez (FR-009): volta ao
  `MaterialPageRoute` padrão e ao toque normal.
