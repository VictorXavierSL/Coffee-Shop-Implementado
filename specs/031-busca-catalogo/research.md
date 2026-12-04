# Research: Busca de Produtos e Catálogo Filtrado por Tipo (onda 3)

**Spec**: [spec.md](spec.md) | **Plano**: [plan.md](plan.md) | **Data**: 2026-12-03

A decisão **D-A** é do dono, tomada no `/speckit-plan` (ver "Clarifications" da spec, sessão
2026-12-03).

## R1. Contrato: uma rota nova paginada, a antiga intacta

- **Decisão**: `GET /catalog/products?q=&categoryId=&limit=&offset=`, com `total` e
  `nextOffset`, serve à busca e ao catálogo. `GET /catalog/popular` devolve os 5 cafés mais
  pedidos (busca vazia sem histórico). O `GET /products` da 1.0.0 continua igual para a grade da
  Home. As duas entram na mesma versão da onda, **1.2.0** (como a 1.1.0 juntou 005, 021-A e
  014-A), em seguida às rotas da 006.
- **Porquê**: FR-006 (20 em 20 com total), FR-009 (total "12 cafés") e FR-012; mudar o
  `GET /products` para paginado quebraria a Home e o contrato 1.0.0 (seria MAJOR).
- **Alternativas**: parâmetros de página no `GET /products` (resposta mudaria de formato);
  duas rotas separadas para busca e catálogo (mesma consulta duas vezes).

## R2. Busca sem diferenciar acentos, sem extensão do Postgres

- **Decisão**: colunas novas `products.search_name` (nome) e `products.search_text` (nome,
  subtítulo, descrição e nome do grão), **normalizadas pelo servidor em Dart** (minúsculas, sem
  acento: `Café` → `cafe`) ao gravar o produto (seed agora; o ADM da 025 grava depois pelo mesmo
  serviço). O termo passa pela mesma normalização e vira `ILIKE … ESCAPE '\'` parametrizado.
- **Porquê**: FR-003 ("cafe" acha "Café"). A extensão `unaccent` pede `CREATE EXTENSION`, que o
  usuário `coffee` do Postgres portátil pode não ter permissão de rodar, e a 1.7.1 pede rodar
  sem administrador.
- **Nota para a 025**: mudar o nome de um grão MUST recalcular `search_text` dos cafés dele.
- **Alternativas**: `unaccent` (permissão de superusuário); normalizar no app (o servidor
  precisa validar e buscar, princípio VIII).

## R3. Ordem dos resultados (FR-004)

- **Decisão**: com termo, a ordem é
  1. nome que **começa** com o termo;
  2. nome que **contém** o termo;
  3. o termo só na descrição, no subtítulo ou no grão;
  4. empates pela nota (calculada das avaliações, 006 R2), da maior para a menor, depois pelo
     nome e pelo id.
  Sem termo (catálogo), vale a ordem do cardápio (`position`).
- **Porquê**: FR-004; desempate pelo id para a paginação não repetir nem pular itens.

## R4. Validação do termo e da página (FR-013)

- **Decisão**:
  - `q`: depois de tirar os caracteres de controle e os espaços das pontas, **2 a 50
    caracteres**. Só espaços conta como vazio, e o app não chama a busca. Acima de 50 → `400`.
  - `categoryId`: o padrão de id da onda 1. Categoria inexistente → lista vazia com `total: 0`
    (o app mostra "Nenhum café deste tipo no momento").
  - `limit`: 1–20, padrão 20. `offset`: 0–10000.
  - No app, o campo aceita no máximo 50 caracteres.
- **Porquê**: FR-013 e edge cases; `%` e `_` viram texto comum pelo `escapeLike` da onda 1.

## R5. Mais pedidos da busca vazia

- **Decisão**: `GET /catalog/popular` usa a mesma contagem do "mais consumido" da 006 (R6 de lá:
  soma das quantidades vendidas, só disponíveis, empate pela ordem do cardápio), limitada a 5.
- **Porquê**: Assumptions da 031 ("mesmo cálculo da indicação do dia").

## R6. Histórico de buscas no aparelho (D-A)

- **Decisão** (do dono): o histórico (últimas 5 buscas, sem repetir, a mais nova primeiro) fica
  no **`flutter_secure_storage`** no Android e no iOS, o mesmo pacote já aprovado na 005 para o
  lembrete. Na **web** fica **só em memória** (some ao fechar a aba). "Limpar" e "Sair" apagam
  tudo. A interface `SearchHistoryStore` mora no `core`; a implementação nativa
  (`SecureSearchHistory`) fica em `lib/app/`, ao lado do `SecureStorageVault`. O app escolhe a
  implementação pela plataforma, no `AppDependencies`, como fez com o `RememberVault`.
- **Constitution**: a exceção 2.1.0 do princípio X citava o pacote "só para o lembrete da conta
  lembrada". Ampliar o uso para o histórico é uma **emenda PATCH (2.1.1)**: mesmo pacote, mesmo
  motivo (guardar no cofre do sistema), sem dependência nova.
- **Grava só depois da busca** com 2 ou mais caracteres que chegou a mostrar a lista (com ou sem
  resultado), para não guardar o que foi digitado pela metade.
- **Alternativas**: só memória (perde ao fechar o app); `shared_preferences` (pacote novo,
  emenda MINOR). Ambas recusadas pelo dono.

## R7. Animação da barra (`search_bar_rise`)

- **Decisão**: uma rota com transição própria (`PageRouteBuilder`), em que a barra da Home voa até
  o topo (posição medida na Home e passada à transição), o fundo da Home esmaece e a tela de
  busca aparece por baixo. Duração **380 ms**, curva suave. Linha do tempo de marcos para o som da
  onda 8 (012 FR-014):

  | Marco | ms |
  |---|---|
  | `lift` (a barra sai do lugar) | 0 |
  | `arrive` (a barra chega ao topo) | 380 |
  | `keyboard` (foco no campo, teclado abre) | 380 |

  Voltar toca a mesma linha do tempo ao contrário. Com "reduzir movimento" (`MediaQuery
  .disableAnimations`), a troca é direta (0 ms). Sair no meio: a animação reverte de onde está (o
  `AnimationController` da rota faz isso).
- **Onde**: a linha do tempo fica no DS (`StateAnimationId.searchBarRise` com a
  `AnimationTimeline`, como as da 003) e entra no `docs/ASSETS.md`; a transição fica no app
  (`lib/app/transitions/search_bar_rise_route.dart`), porque troca de tela é navegação.
- **Exceção à 013** (FR-002): registrada no `docs/ASSETS.md` e na 013 como "não troca".
- **Porquê**: FR-001, SC-001 (até 450 ms).

## R8. Debounce e respostas fora de ordem

- **Decisão**: a ViewModel da busca espera **300 ms** sem digitação (relógio injetável) e só
  busca com 2 ou mais caracteres; cada busca tem um número de geração, e respostas de gerações
  antigas são descartadas (como o `runCompact` da 004 já faz). A paginação ("rolou até o fim")
  pede a próxima página só se `nextOffset` não for `null` e nenhuma página estiver carregando.
- **Porquê**: FR-003 e o edge case "digita rápido".

## R9. Barra inferior e caminhos para o catálogo (FR-011)

- **Decisão**: o `BottomNavBar.coffeeShop` passa a ter 5 abas: Início, Catálogo, Favoritos (cena
  da 006), Sacola e Notificações (a 020 liga na onda 5; hoje mostra a mensagem atual). Caminhos
  para o catálogo:
  1. botão de filtro da Home (sai a mensagem "Filtros avançados chegam na próxima versão");
  2. "Ver todos" ao lado das categorias da Home, já filtrado pela categoria escolhida;
  3. "Ver catálogo" da busca, vazia ou sem resultado;
  4. aba "Catálogo".
- A grade da Home deixa de ter campo de busca próprio: a barra vira um botão que abre a busca
  (FR-015). As categorias da Home continuam filtrando a grade.
- **Porquê**: FR-011, FR-015.

## R10. Componentes do Design System

- `ProductListTile` (criado na 006) é a linha da listagem: foto ou `CoffeeArt`, nome,
  subtítulo, nota, "a partir de R$ X,XX", "+" ou "Indisponível". A busca e o catálogo o
  reutilizam (FR-005, FR-009).
- `SearchBar` (novo componente): o campo de busca do topo, com voltar, "×" e o limite de 50
  caracteres; variante `homeTrigger` (só aparência, abre a busca) e `active` (com foco).
- `SearchHistoryList` (novo): as últimas buscas com "Limpar".
- `StateView.empty` (já existe) cobre "Nenhum café encontrado" e "Nenhum café deste tipo no
  momento", com o botão de ação.

## R11. Portão de segurança de texto (constitution 1.5.0)

| Entrada | Validação no servidor | Consulta | Saída | Testes maliciosos (esteira 009) |
|---|---|---|---|---|
| `q` (busca) | controle removido, espaços das pontas, 2–50 caracteres, senão `400` | normalizado e `ILIKE … ESCAPE '\'` parametrizado; `%` e `_` escapados | o termo aparece no campo e no histórico **só como texto** | `' OR '1'='1`, `<script>alert(1)</script>`, `%`, `_`, quebras de linha, controle, 51 caracteres e 10 000 caracteres → `400` ou lista vazia, nunca `500`, nunca todos os cafés por causa de `%` |
| `categoryId` | padrão de id, senão `400` | parametrizada | — | textos de R8 da 001 → `400` |
| `limit`, `offset` | inteiros nas faixas de R4 | parametrizada | — | `-1`, `abc`, `1e9`, vazio → `400` |
| Histórico no aparelho | — (local) | — | texto | o histórico guarda e mostra `<script>` literalmente (teste de widget) |

## R12. Portão de acesso (constitution 1.6.0)

| Rota | Papel | Registro de ações | Testes de acesso negado |
|---|---|---|---|
| `GET /catalog/products` | cliente logado (como o `GET /products`) | — | sem token → `401`; termos pendentes → `403` |
| `GET /catalog/popular` | cliente logado | — | sem token → `401` |

Nenhuma rota de ADM. O histórico de buscas não vai ao servidor.
