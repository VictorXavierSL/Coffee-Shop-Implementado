# Research: Catálogo, Detalhes do Grão, Avaliações, Favoritos e Indicação do Dia (onda 3)

**Spec**: [spec.md](spec.md) | **Plano**: [plan.md](plan.md) | **Data**: 2026-12-03

Cada item tem a decisão, o porquê e as alternativas. As decisões **D-A**, **D-B** e **D-C** são
do dono, tomadas no `/speckit-plan` (ver "Clarifications" da spec, sessão 2026-12-03).

## R1. Escopo da 006 na onda 3 (regras 3 e 7 do `ONDAS.md`)

- **Decisão**: a onda 3 entrega da 006: US1 (grão, índices, ml), US2 **só leitura**, US3
  (favoritos no servidor) e US4 (indicação do dia). Ficam com as specs donas:

  | Nota cruzada na 006 | Spec dona | Onda |
  |---|---|---|
  | Tela de busca, catálogo, "Ver todos", aba "Catálogo" (FR-001) | 031 | 3, logo depois da 006 |
  | Sino com contador (FR-001) | 020 | 5 |
  | Banner abre Promoções (FR-001) | 022-A | 4 |
  | Personalização abaixo dos tamanhos (FR-005) | 023 | 4 |
  | Avaliar, selo "Comprou este café", "Só quem comprou pode avaliar." (US2 3–6, FR-006a) | 019 | 5 |
  | Avaliação bloqueada e "Em destaque" (FR-006) | 026 | 7 |
  | Som dos toques e do popup | 012 | 8 |

- **Porquê**: regra 7 (nada antes da hora) e decisão **D-B** do dono (nada no lugar do
  "Avaliar" por enquanto).
- **Alternativas**: aviso fixo "Avaliar chega em breve" (recusado pelo dono).

## R2. Nota e total calculados das avaliações (D-A)

- **Decisão**: as colunas fixas `products.rating` e `products.review_count` saem do banco. A
  resposta do produto continua com `rating` e `reviewCount` (contrato 1.0.0 mantido), agora
  calculados: `rating` = média das notas com 1 casa (arredondamento meio para cima), `0` quando
  não há avaliações; `reviewCount` = total. A mesma conta serve à vitrine, aos detalhes e ao
  resumo das avaliações, numa subconsulta única.
- **Seed**: de 3 a 6 avaliações por café, de **clientes de demonstração que compraram o café**
  (cada um com pedidos entregues no seed), para a regra da 019 já valer nos dados. O Iced Latte
  fica sem avaliações ("Ainda sem avaliações").
- **Porquê**: FR-006a (média e total calculados pelo servidor) e D-A. Com números fixos, a média
  não bateria com a lista.
- **Alternativas**: base fixa somada às avaliações novas (recusada pelo dono).

## R3. Clientes de demonstração das avaliações

- **Decisão**: o seed ganha 5 contas de clientes que **não entram no app** (Carla Mendes, João
  Pereira, Marina Rocha, Pedro Alves, Luana Costa): `password_hash` com um valor que nunca confere
  no bcrypt, sem endereço, com os termos aceitos. Cada uma tem 1 ou 2 pedidos entregues no seed,
  com os cafés que avaliou. Listadas em `docs/SIMULACOES.md`.
- **Porquê**: a avaliação é ligada a quem comprou (019); os pedidos delas também dão volume para
  o "mais consumido da loja" (R6), que hoje só teria os 2 pedidos da Ana.
- **Nome exibido**: primeiro nome + inicial do sobrenome ("Carla M."), montado no **servidor**
  (LGPD: o app nunca recebe o nome completo nem o id de quem avaliou).
- **Alternativas**: guardar só o nome do autor na avaliação, sem conta (quebraria a regra "uma
  por cliente por café" e a 019).

## R4. Grão, perfil sensorial e ml

- **Decisão**:
  - Tabela `beans` (nome, origem, torra, chave da ilustração) e `products.bean_id`. Um grão serve
    a vários cafés (a 031 busca pelo nome do grão).
  - Índices em `products` (`bitterness`, `sweetness`, `acidity`, `body`), `NUMERIC(2,1)`, de 0 a
    5 em passos de 0,5, **nulos permitidos**: nulo = índice ausente, que o app **oculta** (edge
    case da spec), diferente de 0 (5 grãos claros).
  - `product_sizes.ml` por produto e tamanho; padrão P = 150, M = 250, G = 350 (Assumptions).
- **No contrato**: `bean` (objeto ou `null`), `profile` (quatro números ou `null`) e
  `sizes[].ml`. Campos novos, então MINOR (1.2.0); apps antigos os ignoram (FR-008 da 001).
- **Porquê**: FR-002, FR-003, FR-005. Os índices no produto (e não no grão) porque o mesmo grão
  vira bebidas de perfis diferentes (Americano × Caffe Mocha).
- **Alternativas**: perfil no grão (perderia a diferença entre bebidas); tabela própria de
  índices (mais junções sem ganho).

## R5. Favoritos no servidor

- **Decisão**: tabela `favorites` (conta, produto, data), chave dupla. Rotas:
  `GET /me/favorites` (produtos completos, do mais recente), `PUT /me/favorites/{productId}` e
  `DELETE /me/favorites/{productId}`, ambas **idempotentes** (`204`, repetir não muda nada).
  Produto inexistente → `404 product_not_found`. Café indisponível pode continuar favorito (aparece
  com o selo de indisponível). Sem limite próprio: a chave dupla já limita ao tamanho do cardápio.
- **No app**: o `FavoritesStore` passa a carregar os ids do servidor ao abrir a Home e a gravar
  cada toque com **atualização otimista**: o coração muda na hora; se a gravação falhar, volta
  ao estado anterior e aparece a mensagem curta "Não foi possível salvar o favorito." (erros de
  rede seguem a 004). O store é limpo no logout.
- **Caixa de favoritos**: vira uma **cena própria** (`lib/scenes/favorites/`), aberta pela aba
  "Favoritos" da barra inferior, como na prévia 04 (tela com título "Favoritos"). Hoje a aba só
  filtra a grade da Home. A cena lê `GET /me/favorites`, então mostra também cafés que não estão
  na grade atual.
- **Porquê**: FR-007, SC-003 (outro aparelho vê os mesmos favoritos), prévia 04.
- **Alternativas**: `POST` alternando (não idempotente, perigoso com repetição da 004); manter a
  aba como filtro da Home (não mostra o que está fora da grade e diverge da prévia).

## R6. Indicação do dia: cálculo no servidor

- **Decisão**: `GET /me/recommendation` calcula a sugestão numa função **pura** do servidor
  (`Recommender.pick`), alimentada por três consultas parametrizadas: os itens dos últimos 5
  pedidos da conta, os cafés disponíveis (com categoria e grão) e o total vendido por café na loja.
  Regras, em ordem:
  1. **Sem pedidos** da conta → o café disponível **mais consumido da loja** (soma das
     quantidades); empate pela ordem do cardápio. Motivo `most_ordered`.
  2. **Com pedidos**: para cada café pedido, do mais recente ao mais antigo, procura cafés
     disponíveis da **mesma categoria** e depois do **mesmo grão** que a conta **ainda não pediu**;
     o primeiro encontrado (desempate: mais consumido na loja, depois a ordem do cardápio) vence.
     Motivo `your_orders`, com `basedOn` (o café pedido) e `relation` (`category` ou `bean`).
  3. Se todos os relacionados já foram pedidos, o relacionado mais consumido na loja (mesmo
     motivo); se não houver nenhum, cai na regra 1.
  4. Nenhum café disponível → `204 No Content` (o app não mostra nada).
- **Determinística**: os mesmos dados dão a mesma indicação, o que deixa SC-005 testável. O
  "aleatório" da spec é o **sorteio de mostrar ou não** (R7).
- **Porquê**: FR-009 e princípio V (regra de recomendação no servidor).
- **Alternativas**: sortear entre os candidatos (teste frágil, sem ganho para o cliente).

## R7. Sorteio do popup (D-C)

- **Decisão**: a resposta de `GET /me/recommendation` traz `chance` (0 a 1), lida da variável
  nova `RECOMMENDATION_CHANCE` do servidor, padrão **0,25** (decisão do dono: 25%). O app, depois
  de a Home carregar **sem erro**, pede a indicação em segundo plano e sorteia com um `Random`
  injetado: mostra se `random < chance`. Uma vez por **abertura do app** (marcador em memória no
  `AppDependencies`, zerado só quando o app reinicia; voltar à Home não sorteia de novo).
- Nunca aparece: sobre uma inter tela (a 004 tem prioridade), no login, se a Home falhou, se a
  indicação falhou ou veio `204` (falha silenciosa, sem tela de erro: edge case da spec).
- **Porquê**: D-C (chance no servidor, sorteio no app); FR-008; o teste controla o sorteio.
- **Alternativas**: chance fixa no app (precisaria de versão nova para mudar); sorteio no servidor
  (cada chamada sorteia de novo; mais difícil de testar a tela).

## R8. Avaliações: leitura paginada

- **Decisão**: `GET /products/{id}/reviews?limit=&offset=`, com `limit` 1–20 (padrão 5) e
  `offset` 0–10000 (padrão 0). Resposta: `average`, `total`, `items` (id, nome exibido, nota,
  comentário ou `null`, data) do mais recente ao mais antigo, e `nextOffset` (`null` no fim). Os
  detalhes do café carregam as 5 primeiras **à parte**, com o loading compacto da 004 na seção:
  se falharem, o resto da tela continua (edge case). "Ver mais" pede as próximas 5 na mesma
  seção.
- **Porquê**: FR-006 (até 5, com opção de ver mais) e o edge case de falha isolada.
- **Alternativas**: avaliações dentro de `GET /products/{id}` (uma falha derrubaria a tela);
  cursor por data (mais complexo sem necessidade com poucos itens).

## R9. Ilustrações substituíveis (FR-010)

- **Decisão**: no Design System, pasta nova `lib/src/illustrations/` com:
  - `BeanGlyph`: o grão dos índices (cheio, meio, vazio), desenhado em `CustomPainter` como na
    prévia 04 (claro = nulo, escuro = máximo);
  - `BeanBagArt`: o saco de grão, escolhido por uma **chave** (`illustration` do grão, vinda do
    servidor), num registro `BeanBagRegistry` com uma arte padrão para chaves desconhecidas.
  - Catálogo das chaves e do passo a passo da troca em `docs/ASSETS.md`.
- **Porquê**: FR-010 e princípio X (imagens em local separado e identificado); o servidor não
  manda imagem, só a chave, e trocar a arte não mexe nas cenas.
- **Alternativas**: imagens PNG em `assets/` (perde o tema escuro e o meio grão desenhado).

## R10. Componentes novos do Design System

| Componente | Variantes (Factory) | Uso |
|---|---|---|
| `BeanScale` | `index(label, value)` | um índice: rótulo, 5 `BeanGlyph`, valor "3,5" (FR-004, reutilizável) |
| `BeanCard` | `make(name, origin, roast, artKey)` | o grão com o saco, como na prévia 04 |
| `RatingSummary` | `make(average, total)`, `empty()` | "4,8 ★★★★★ 5 avaliações" ou "Ainda sem avaliações" |
| `ReviewTile` | `make(author, rating, date, comment)` | uma avaliação; comentário sempre como texto |
| `RecommendationDialog` | `make(title, reason, art)` | o popup: "INDICAÇÃO DO DIA", café, motivo, "Ver café" e "Agora não" |
| `ProductListTile` | `make(...)`, `unavailable(...)` | linha de café com coração (Favoritos; a 031 reutiliza na listagem) |

O `SelectableChip.size` ganha a legenda do volume ("250 ml"). Rótulos dos tamanhos na tela:
**P/M/G** (constitution, "Tamanhos"); códigos `S/M/L` só na API (decisão vigente).

## R11. Portão de segurança de texto (constitution 1.5.0)

| Entrada ou texto de fora | Validação no servidor | Consulta | Saída | Testes maliciosos (esteira 009) |
|---|---|---|---|---|
| `productId` no caminho (`/products/{id}`, `/reviews`, `/me/favorites/{id}`) | `^[a-z0-9_]{1,40}$` (`Validator.pathId`), senão `400` | parametrizada (`@id`) | não volta ao cliente | textos de R8 da 001 em cada rota → `400`, nunca `500` |
| `limit` e `offset` (avaliações) | inteiros nas faixas de R8, sem sinal nem espaço | parametrizada | — | `-1`, `1e9`, `abc`, `5;DROP`, vazio, gigante → `400` |
| `q` e `categoryId` (Home; a 031 assume a busca) | já validados na onda 1 (FR-011): até 60 caracteres, controle removido, `%`/`_` como texto | `ILIKE … ESCAPE` parametrizado | o termo só volta como texto | já na bateria (portão 1.5.0) |
| Comentário e nome de quem avaliou (seed agora; 019 grava na onda 5) | 019 valida a gravação; o banco já limita 250 caracteres e proíbe comentário em branco | parametrizada | **sempre `Text`** no app, nunca HTML | teste de widget: `<script>` e quebras de linha aparecem literalmente no `ReviewTile` |
| Nome, origem e chave da ilustração do grão (seed; ADM na onda 7, 025) | `CHECK` no banco (tamanho; chave com o padrão de id) | parametrizada | texto; chave desconhecida → arte padrão | chave maliciosa cai na arte padrão |

O log segue sem corpo de requisição (onda 1). Nenhuma rota nova recebe corpo de texto livre.

## R12. Portão de acesso (constitution 1.6.0)

| Rota | Papel | Dono dos dados | Registro de ações | Testes de acesso negado |
|---|---|---|---|---|
| `GET /products/{id}/reviews` | cliente logado | público para quem está logado | — | sem token → `401`; termos pendentes → `403 terms_acceptance_required` |
| `GET /me/favorites`, `PUT`/`DELETE /me/favorites/{id}` | cliente logado | só a própria conta (o id vem da sessão, nunca do caminho) | — (não é ação de ADM) | sem token → `401`; a conta B não vê nem altera os favoritos da A |
| `GET /me/recommendation` | cliente logado | só os próprios pedidos | — | sem token → `401`; a indicação da B não usa os pedidos da A |

Nenhuma rota de ADM nesta spec.

## R13. Base antiga e reset

- **Decisão**: a migração `005_catalog.sql` cria as tabelas e colunas novas e remove `rating` e
  `review_count`. O `SeedBase.upgradeIfOutdated` passa a restaurar a base também quando há contas
  mas **nenhum grão** (base das ondas 1 e 2), do mesmo jeito que fez na onda 2 com os termos. O
  reset esvazia as tabelas novas.
- **Porquê**: sem grãos e avaliações, a vitrine mostraria todos os cafés com "Ainda sem
  avaliações" e sem perfil.
