# Implementation Plan: Catálogo, Detalhes do Grão, Avaliações, Favoritos e Indicação do Dia (onda 3)

**Branch**: `dev` (diretório `specs/006-catalogo-detalhes-produto`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/006-catalogo-detalhes-produto/spec.md`

**Escopo**: primeira spec da **onda 3** (006 → 031). Estende a onda 1 (Home, Detalhes, catálogo
do contrato 1.0.0) e a onda 2 (contrato 1.1.0, barreira dos termos, `PostLoginRouter`). As notas
cruzadas ficam com as specs donas (research R1): busca, catálogo e aba "Catálogo" → **031** (logo
depois, na mesma onda); sino → 020 (onda 5); banner → Promoções e personalização → 022-A e 023
(onda 4); avaliar e selo de compra → 019 (onda 5); bloqueio e destaque de avaliações → 026 (onda
7); sons → 012 (onda 8).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes de
qualquer `/speckit-implement` (ponto 44 da linha do tempo).

## Summary

Os detalhes do café ganham o **grão** (nome, origem, torra e o saco desenhado), os **índices**
de amargor, doçura, acidez e corpo em **5 grãos** do claro ao escuro (com meio grão), e o
**volume em ml** de cada tamanho. As **avaliações** aparecem só para leitura, com média e total
**calculados pelo servidor** a partir das avaliações do seed (decisão D-A). Os **favoritos** passam
a ser gravados na conta, no servidor, com uma **caixa de favoritos** própria. Ao abrir o app, um
**popup da indicação do dia** aparece com **25%** de chance (decisão D-C): o servidor calcula a
sugestão pelos últimos pedidos ou pelo mais consumido da loja e manda a chance; o app sorteia.
O contrato sobe para **1.2.0** (MINOR).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (máquina atual: Flutter 3.50.1, Dart 3.14.0).

**Primary Dependencies**: as das ondas 1 e 2. **Nenhuma nova** no app nem no servidor (as
ilustrações são `CustomPainter`, como as animações da 003).

**Storage**: Postgres local; migração `005_catalog.sql` ([data-model.md](data-model.md)). No app,
os favoritos ficam no `FavoritesStore` só em memória, carregados do servidor.

**Testing**: bateria 1.2.0 em `packages/api_contract` contra o simulador e o servidor (regras 1–6
do [contrato](contracts/catalog-1.2.0.md)); `Recommender.pick` com testes de unidade (função
pura); integração com Postgres (avaliações, favoritos entre sessões, indicação, upgrade da base);
testes das ViewModels (detalhes, Home, favoritos, popup com sorteio injetado); testes de widget
do DS (`BeanScale` com meio grão, `ReviewTile` com texto malicioso literal).

**Target Platform**: web (Chrome e celular pelo link) e Android/iOS.

**Project Type**: app móvel/web Flutter + servidor de demonstração (Mobile + API).

**Performance Goals**: troca de tamanho sem espera (SC-002: só estado local, sem chamada); a
indicação do dia não atrasa a Home (pedida depois de ela carregar); avaliações em < 300 ms no
servidor local (consulta com índice).

**Constraints**: avaliações falham sem derrubar os detalhes; o popup nunca sobre uma inter tela
nem no login; índice ausente oculto (diferente de 0); dados de negócio só do servidor
(princípio V), inclusive a chance do popup.

**Scale/Scope**: 1 cena nova (`favorites`) e 2 cenas alteradas (`home`, `product_detail`); 5
rotas novas e 2 alteradas; 3 tabelas novas e 2 alteradas; 6 componentes novos e 2 ilustrações no
DS; 5 contas de demonstração novas (só para as avaliações).

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.*

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Média, total, recomendação e favoritos no servidor; `core` com modelos e repositórios; o DS recebe texto já formatado ("3,5", "Carla M.", "250 ml") e não conhece `Product`. |
| II. Cenas MVVM | OK. `favorites` nova com os cinco papéis; o popup é aberto pelo `HomeCoordinator`; a ViewModel da Home decide (sorteio injetado), sem `BuildContext`. |
| III. DS fiel à prévia 04 | OK. Grupo 2 da prévia: cartão do grão com o saco, índices em grãos com meio grão, tamanhos com ml, avaliações, caixa de favoritos e o popup "INDICAÇÃO DO DIA". Onde a prévia diverge da spec, vale a spec: sem "Avaliar" (D-B) e chance de 25% (D-C), em vez do "Avaliar ✎" e dos 50% da prévia. |
| IV. Componentes = VM + Factory + Component | OK. `BeanScale`, `BeanCard`, `RatingSummary`, `ReviewTile`, `RecommendationDialog`, `ProductListTile` com os três arquivos, exportados e no Sample App (research R10). |
| V. Servidor como única fonte | OK. Grão, índices, ml, avaliações, favoritos, indicação e chance vêm do servidor; o `MockApiClient` espelha só para os testes. |
| VI. Contrato primeiro | OK. 1.2.0 ([contracts/catalog-1.2.0.md](contracts/catalog-1.2.0.md)) e bateria antes do simulador, do servidor e do app; `docs/API.md` e `API_CHANGELOG.md` na mesma fatia. `PUT`/`DELETE` idempotentes; `GET` não altera nada. |
| VII. Simulações documentadas | OK. Não há integração externa nova. As 5 contas de demonstração das avaliações, a regra da indicação e a `RECOMMENDATION_CHANCE` entram em `docs/SIMULACOES.md`. |
| VIII. Segurança de mercado | OK. Portão de texto (1.5.0): research R11, com cada campo e os testes maliciosos. Portão de acesso (1.6.0): research R12; dados só da própria conta, sem id de usuário no caminho. Nome de quem avaliou reduzido a "Carla M." (LGPD). |
| IX. Testabilidade | OK. `Recommender.pick` puro; sorteio e relógio injetados; fakes dos novos `*Server`. |
| X. Dependências mínimas | OK. Nenhuma dependência nova. Ilustrações em `lib/src/illustrations/`, com catálogo em `docs/ASSETS.md` (FR-010). |
| Moeda, Palmas, dados de demonstração | OK. Preços em R$ inalterados; contas e grãos novos listados na documentação. |
| README prevalece | Sem divergência com o README. O `docs/API.md` mostra a nota fixa do seed no exemplo de produto (`"reviewCount": 230`); muda na entrega, conforme D-A (aprovada pelo dono). A prévia 04 e a decisão vigente "Popup do dia: 50%" da linha do tempo passam a 25% (D-C). |

**Resultado**: aprovado, sem exceções.

## Project Structure

### Documentation (this feature)

```text
specs/006-catalogo-detalhes-produto/
├── spec.md
├── plan.md              # este arquivo
├── research.md          # R1–R13 (decisões D-A, D-B e D-C do dono)
├── data-model.md        # migração 005_catalog, seed, modelos do app
├── quickstart.md        # 13 cenários na tela + comandos de teste
├── contracts/
│   └── catalog-1.2.0.md # fatia do contrato (vira YAML no openapi.yaml)
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
packages/api_contract/
├── openapi.yaml                          # 1.2.0: Product (+bean, +profile, +ml), rotas novas
└── lib/src/contract_suite.dart           # grupo "catálogo 1.2.0" (regras 1–6)

packages/core/lib/src/
├── models/models.dart                    # Bean, SensoryProfile, Review, ReviewPage, Recommendation; ml
├── api/mock_api_client.dart (+ mock_*)   # simulador 1.2.0 (mesmo seed)
├── repositories/repositories.dart        # reviews, favoritos, indicação
└── favorites/favorites_store.dart        # carregado do servidor, otimista, limpo no logout

packages/design_system/lib/src/
├── illustrations/                        # BeanGlyph, BeanBagArt + BeanBagRegistry (FR-010)
└── components/
    ├── bean_scale/  bean_card/  rating_summary/  review_tile/
    ├── recommendation_dialog/  product_list_tile/
    └── selectable_chip/                  # tamanho com a legenda "250 ml"

server/
├── migrations/005_catalog.sql
├── lib/src/catalog/
│   ├── catalog_routes.dart               # Product 1.2.0; GET /products/{id}/reviews
│   ├── favorites_routes.dart             # GET/PUT/DELETE /me/favorites
│   ├── recommendation_routes.dart        # GET /me/recommendation
│   └── recommender.dart                  # Recommender.pick (função pura)
├── lib/src/config.dart                   # RECOMMENDATION_CHANCE
└── lib/src/seed/seed_base.dart           # grãos, índices, ml, 5 clientes, pedidos, avaliações; upgrade

lib/
├── app/app_dependencies.dart             # FavoritesRepository, marcador "popup já sorteado"
└── scenes/
    ├── home/            # favoritos do servidor; popup da indicação; aba Favoritos → cena nova
    ├── product_detail/  # grão, índices, ml, avaliações paginadas, favorito gravado
    └── favorites/       # nova (5 papéis): lista, desfavoritar, estado vazio

docs/  API.md, API_CHANGELOG.md (1.2.0), SIMULACOES.md, ASSETS.md (ilustrações), DESIGN_SYSTEM.md,
       ARQUITETURA.md (cena favorites, fluxo do popup), INTER_TELAS.md (loadings e erros novos)
README.md  funcionalidades (detalhes, favoritos, popup), tabela do contrato 1.2.0, .env
```

**Structure Decision**: a mesma das ondas 1 e 2 (app + `packages/*` + `server/`), sem pacote novo.

## Configuração nova do servidor (`.env.example`)

| Variável | Padrão | Para quê |
|---|---|---|
| `RECOMMENDATION_CHANCE` | `0.25` | chance (0 a 1) de o app mostrar o popup da indicação do dia em cada abertura |

## Inter telas (004) desta spec

| Fluxo | Quando | Loading | Erro |
|---|---|---|---|
| Detalhes | Avaliações (primeira página e "Ver mais") | compacto na seção | compacto na seção, com "Tentar novamente"; o resto da tela fica |
| Detalhes / Home / Favoritos | Gravar favorito | nenhum (otimista) | volta o coração e mostra "Não foi possível salvar o favorito."; sem internet e fora do ar seguem a 004 |
| Favoritos | Abrir a caixa | tela inteira "Buscando seus favoritos…" | catálogo da 004 |
| Home | Indicação do dia | nenhum (em segundo plano) | nenhum: o popup simplesmente não aparece |

## Ordem de implementação (para o `/speckit-tasks`)

1. Contrato 1.2.0 + `docs/API.md` + `API_CHANGELOG.md` + bateria (falhando).
2. Simulador (`MockApiClient`) passando a bateria, com o mesmo seed.
3. Servidor: migração, seed e upgrade, Product 1.2.0 com média calculada, avaliações, favoritos,
   `Recommender` + rota, `RECOMMENDATION_CHANCE`; bateria e integração com Postgres.
4. `core`: modelos, repositórios, `FavoritesStore` do servidor.
5. DS: ilustrações e 6 componentes + Sample App + `docs/ASSETS.md`.
6. App: detalhes (grão, índices, ml, avaliações), cena de favoritos, Home (favoritos e popup);
   testes das ViewModels e um teste de fluxo (favoritar → sair → entrar → favoritos).
7. Docs, README e linha do tempo.

## Complexity Tracking

Sem violações da constitution.
