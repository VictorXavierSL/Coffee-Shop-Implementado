# Quickstart — validar a 004 (onda 1)

Modelos: [data-model.md](data-model.md). Requer a 002 base (servidor) e a 003 (componentes).

1. **Loading (US1, SC-002)** — servidor com atraso artificial (`SERVER_DEBUG_DELAY_MS`, só em
   desenvolvimento) de 1 s: percorrer Launch, Login, Home, Detalhes, Pedido e Acompanhamento e
   ver o café fumegante com a frase certa; com atraso 0, nenhum loading pisca.
2. **Mínimo de 600 ms** — atraso de 350 ms: o loading aparece e fica ≥ 600 ms.
3. **Fora do ar (US2)** — parar o servidor e tocar em algo: tela fora do ar; "Tentar novamente"
   com o servidor parado → letreiro tenta ligar e apaga (mesma tela); subir o servidor e tentar
   → letreiro liga, café passa e a ação continua.
4. **Sem internet** — desligar a rede do emulador/aparelho: tela sem internet (não a de fora do
   ar); religar: em até ~3 s (queda curta) ou ~18 s (queda longa) os arcos voltam e a tela sai sozinha; no
   Chrome, volta na hora pelo evento `online`; "Tentar novamente" confere na hora.
5. **Catálogo** — provocar: café inexistente (copo vazio), pedido de outro cliente
   (`order_not_found`), senha errada (mensagem no formulário), carrinho vazio, Iced Latte
   (indisponível): cada um com o texto e a ação do catálogo; nenhum texto técnico (SC-004).
6. **Prioridade (US3)** — servidor parado com sessão expirada: só fora do ar; ao voltar e
   tentar, vai ao login com "Sessão expirada. Entre novamente.".
7. **Não empilhar (SC-006)** — tocar várias vezes em "Tentar novamente" com o servidor parado:
   uma única tela.
8. **Testes** — `flutter test` na raiz (inclui `test/app/inter_screens/`): verdes, sem servidor.

## Resultado (2026-12-02, Flutter 3.50.1)

| Cenário | Automático (sem servidor) | Na tela |
|---|---|---|
| 1. Loading | ✅ `test/scenes/inter_screens_scenes_test.dart` (frase do login depois de 300 ms; resposta rápida sem loading) | ⏳ dono, com `SERVER_DEBUG_DELAY_MS=1000` |
| 2. Mínimo de 600 ms | ✅ `test/app/inter_screens/loading_gate_test.dart` (299/301/600 ms, erro dentro do mínimo) | ⏳ dono, com `SERVER_DEBUG_DELAY_MS=350` |
| 3. Fora do ar | ✅ controller e cenas (retry falha → mesma tela; retry ok → dados por baixo, troca quando o café cobre) | ⏳ dono |
| 4. Sem internet | ✅ classificação no `HttpApiClient`; consultas 3/6/12/15 s ±20 %, evento `online`, leitura repete sozinha, envio não | ⏳ dono (Chrome: DevTools > Network > Offline) |
| 5. Catálogo | ✅ todo código do `openapi.yaml` tem linha; textos sem código HTTP; copo vazio, formulário, pagamento | ⏳ dono |
| 6. Prioridade | ✅ fora do ar + 401 → só fora do ar; ao repetir com 401 → login, carrinho mantido | ⏳ dono |
| 7. Não empilhar | ✅ três falhas seguidas → uma tela, mesma chave de idempotência | ⏳ dono |
| 8. Testes | ✅ raiz 60, `core` 99, `design_system` 34, `api_contract` 17, `server` 115; `flutter analyze` sem avisos; `flutter build web` ok | — |

Nota: a tarefa T022 fica aberta até a conferência na tela (como a T042 da 002).
