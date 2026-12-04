# Research — 013 (Transições)

- **R1 — Builder do tema, não rota nova**: trocar o `pageTransitionsTheme` muda todas as telas sem tocar
  em nenhuma (FR-009) e preserva o gesto de voltar do iOS (Cupertino) e o voltar preditivo do Android.
  Alternativa (rota própria `PageRouteBuilder`) perderia o gesto do iOS.
- **R2 — Duração**: 300 ms, igual ao som de transição (012 FR-014: "0 começa · 300 termina"), dentro da faixa 200–350 ms; `tab_fade` mantém os 220 ms da onda 3.
- **R3 — Reduzir movimento**: `MediaQuery.disableAnimations` → esmaecer de 120 ms, sem deslizar nem crescer.
- **R4 — Um som por ação**: o observador sabe que houve troca; o `AppSounds` guarda o instante do último
  toque e o corta se a transição começar em até 120 ms.
- **R5 — Som**: `transition` = `whoosh` da prévia 04 (ruído passa-faixa 420→1300 Hz, 300 ms), ~70% do
  volume dos toques.
