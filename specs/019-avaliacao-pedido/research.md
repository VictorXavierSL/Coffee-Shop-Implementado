# Research: Avaliação do Pedido e dos Cafés (019, onda 5)

"R-x" = decisão técnica deste plano; "A-x" = **a confirmar com o dono**.

## R1. Escopo da onda 5 e notas cruzadas

| Item | Onda | Motivo |
|---|---|---|
| Tela de avaliação, "Como foi o pedido?", um café por vez, editar, convite no detalhamento e nos detalhes do café, selo "Comprou este café" | 5 | dono da spec |
| (006) link "Avaliar este café" e "Só quem comprou pode avaliar." nos detalhes do café | 5 | nota cruzada da onda 3 |
| (016 FR-032) botão "Avaliar pedido" e cartão "Avalie seu pedido" | 5 | mesma onda |
| Moderação (bloquear, excluir, destacar) e leitura das avaliações do pedido pelo ADM | 7 (026) | o modelo já guarda `status` (`visible`/`hidden`) para não mudar a tabela depois |
| Conta excluída mostrada como "Cliente" | 6 (021-B) | a exclusão chega com a 021-B; a leitura já trata `user_id` nulo |
| Sons das estrelas e do enviar | 8 (012) | regra 5 |
| Testes maliciosos na esteira (FR-014) | 7 | decisão do dono; **a proteção** é feita agora (R4) |

## R2. "Recebido" (FR-001, FR-004)

- **Decision**: pedido recebido = `status` em `delivered`, `completed` ou `picked_up` (016). Cafés
  "comprados" = itens de pedidos recebidos do cliente. Pedido em análise (divergência, 016) continua
  `delivered` para o cliente e **pode** ser avaliado, porque o cliente confirmou que recebeu; o
  edge case "em validação humana" da spec fala do pedido **sem** confirmação do cliente
  (`at_door` com `absent`), que não é recebido. Ver A-1.

## A-1. Pedido "entregue" com divergência pode ser avaliado? (a confirmar)

- A spec diz que o botão não aparece "em validação humana". Na 016 a divergência (cliente
  confirmou, entregador marcou ausente) é **escondida** do cliente (SC-008): esconder o botão
  revelaria a análise. **Proposta**: mostrar o botão sempre que o cliente vê "Pedido entregue".
- **Por que a confirmar**: muda a leitura literal de um edge case.

## R3. Uma avaliação por café, a do segundo pedido edita (FR-005)

- `product_reviews` (005) ganha `order_id` (pedido de origem, o mais recente) e `status`;
  `UNIQUE (product_id, user_id)` já existe. `PUT /me/reviews/products/{productId}` faz *upsert*
  (`INSERT … ON CONFLICT (product_id, user_id) DO UPDATE`), idempotente por natureza (FR-011).
- Avaliação do pedido: tabela nova `order_ratings` (uma por pedido, `PUT
  /orders/{id}/rating`, mesmo *upsert*).
- Média e total do café: recalculados pela consulta (como hoje na 006); nenhuma coluna
  desnormalizada.

## R4. Segurança de texto (FR-014, constitution 1.5.0)

| Ponto | Proteção |
|---|---|
| Injeção de SQL | todas as consultas parametrizadas (`@param` do pacote `postgres`), nenhuma montada por concatenação; teste de unidade mostra o comentário `' OR '1'='1` gravado como texto |
| Tamanho e formato | servidor: `TextRules.reviewComment` — remove controle (exceto `\n`) e invisíveis (U+200B–U+200F, U+2060, U+FEFF, bidi U+202A–U+202E, U+2066–U+2069), `trim`, vazio → `null`, **> 250 graphemes** → `422 validation_failed` (contagem por `characters`, como o cliente vê); banco: o `CHECK` existente; app: contador e corte em 250 graphemes (só ajuda) |
| Quebras de linha | no máximo 3 seguidas (as demais viram uma); nos detalhes do café aparecem como quebras de texto |
| XSS e golpes | o app mostra o comentário só com `Text` (nunca HTML, Markdown nem link clicável); a API devolve JSON (`application/json`), nunca HTML |
| Nome do autor | vem do servidor como "Carla M." (006), nunca o texto bruto do perfil |
| Testes maliciosos | `' OR '1'='1`, `<script>alert(1)</script>`, `"><img onerror>`, quebras de linha, controle, invisíveis, 251 graphemes com emoji, 10 kB → listados para a esteira (009, onda 7); o teste de unidade do `TextRules.reviewComment` entra agora (é a proteção) |

## R5. Rascunho que não se perde (FR-011, edge case)

- A ViewModel guarda nota e comentário em memória enquanto a tela está aberta; falha de rede mostra
  a inter tela da 004 e, ao voltar, os campos continuam preenchidos. Sem gravar no aparelho (o
  texto é do cliente e curto; fechar a tela descarta, como em outros formulários).

## R6. Contrato

- `ProductDetail` ganha `myReview: MyReview|null` e `canReview: boolean` (o servidor decide se o
  cliente comprou, FR-004); `Review` ganha `verifiedPurchase: boolean` (selo).
- `Order` ganha `rating: { orderRated, pendingProducts[] }` para o cartão "Avalie seu pedido".
