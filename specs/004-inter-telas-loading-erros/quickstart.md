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
