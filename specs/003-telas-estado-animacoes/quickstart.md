# Quickstart — validar a 003 (onda 1)

Modelos: [data-model.md](data-model.md). Referência visual: `/visual-nao-implementado-04`.

## Pré-requisitos

Flutter ≥ 3.27 (zip portátil, sem administrador). Nenhum servidor é necessário.

## Cenários (Sample App: `cd packages/design_system/example && flutter run -d chrome`)

1. **Catálogo de animações (FR-001, FR-004)** — seção "Telas de estado": cada id da tabela do
   data-model aparece com título, mensagem e ação, e um botão "Repetir" que toca de novo.
2. **Tema claro e escuro (FR-008)** — alternar o tema: todas continuam legíveis, sem cor fixa.
3. **Uma vez e quadro final (012 FR-014)** — cada tela de estado para no quadro final; só o
   café fumegante fica em laço.
4. **Resultado do pagamento (US3)** — aprovado, recusado e estornado: o símbolo e o texto só
   aparecem depois de a tela ficar coberta; não avança sozinho; o toque em um botão faz o
   líquido/fumaça seguir subindo e revelar o destino de baixo para cima.
5. **Recuperação (A6)** — em "fora do ar", "algo deu errado" e "café indisponível", alternar
   "simular sucesso/falha" e tocar na ação: sucesso → recuperação + café passando; falha →
   animação de falha, mesma tela; toques durante a animação são ignorados.
6. **Sem internet (US2, cenário 4)** — "simular volta da rede": os arcos voltam e a tela sai
   com o café passando.
7. **Reduzir movimento (FR-006)** — ligar "remover animações" no aparelho/navegador: todas
   mostram o quadro final estático com o mesmo texto.
8. **Troca sem mexer em cenas (US5, SC-002)** — seguindo `docs/ASSETS.md`, registrar outro
   builder para `coffee_spilled`: a nova animação aparece em todas as telas, 0 arquivos de cena
   alterados.
9. **Animação faltando (edge case)** — remover temporariamente o builder de um id: aparece a
   ilustração estática padrão, sem erro.
10. **Testes** — `cd packages/design_system && flutter test`: verdes.
11. **Desempenho (SC-004)** — no Sample App em modo profile (`flutter run --profile` num
    emulador/aparelho), abrir o DevTools > Performance e tocar cada animação: nenhum quadro acima
    de 16 ms de forma repetida (sem travamentos perceptíveis).
