# Implementation Plan: Busca de Produtos e Catálogo Filtrado por Tipo (onda 3)

**Branch**: `dev` (diretório `specs/031-busca-catalogo`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/031-busca-catalogo/spec.md`

**Escopo**: segunda spec da **onda 3**, depois da 006 (usa o Product 1.2.0 com grão e nota
calculada, o `ProductListTile` e a cena `favorites`). Fica com a busca, a listagem, o catálogo e a
aba "Catálogo" (notas cruzadas da 006, research R1 de lá). O som da animação da barra fica na 012
(onda 8), pelos marcos de research R7.

## Summary

Tocar na barra da Home abre uma **tela de busca** própria, com a barra subindo ao topo em 380 ms
(`search_bar_rise`). A busca vai ao servidor (2 a 50 caracteres, pausa de 300 ms), sem diferenciar
acentos, com a ordem nome que começa, nome que contém, descrição ou grão. Os resultados vêm em
páginas de 20. Com o campo vazio, aparecem as últimas 5 buscas do aparelho (no
`flutter_secure_storage` no celular e em memória na web, decisão D-A) ou os cafés mais pedidos.
A **tela de catálogo** lista todos os cafés com filtro por categoria e o total, aberta por quatro
caminhos, inclusive a aba nova "Catálogo". O contrato continua na **1.2.0** (segunda fatia da
onda).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27 (máquina atual: Flutter 3.50.1, Dart 3.14.0).

**Primary Dependencies**: as das ondas 1, 2 e da 006. **Nenhuma nova**: o histórico usa o
`flutter_secure_storage` já instalado (emenda 2.1.1).

**Storage**: Postgres local; migração `006_search.sql` ([data-model.md](data-model.md)). No app,
o histórico de buscas no aparelho (research R6).

**Testing**: bateria "busca 1.2.0" (regras 1–8 do [contrato](contracts/search-1.2.0.md)) contra o
simulador e o servidor; `SearchText.normalize` com a mesma tabela de casos no `core` e no
servidor; ViewModels de busca (debounce com relógio falso, respostas fora de ordem, paginação,
histórico) e de catálogo (filtro, total, vazio); teste de widget da animação (duração e
"reduzir movimento"); texto malicioso no histórico mostrado como texto.

**Target Platform**: web (Chrome e celular pelo link) e Android/iOS.

**Project Type**: app móvel/web Flutter + servidor de demonstração (Mobile + API).

**Performance Goals**: barra no topo em até 450 ms (SC-001, 380 ms no plano); busca em < 300 ms
no servidor local com 7 a algumas centenas de cafés (`ILIKE` sobre colunas normalizadas; acima
disso, um índice trigram fica como evolução, sem extensão agora).

**Constraints**: loading da busca sempre compacto (FR-006); respostas antigas descartadas; o
histórico nunca vai ao servidor; a grade da Home deixa de filtrar por texto (FR-015).

**Scale/Scope**: 2 cenas novas (`search`, `catalog`) e 1 alterada (`home`); 2 rotas novas; 1
tabela alterada; 2 componentes novos no DS e 1 animação nova; barra inferior com 5 abas.

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.*

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Busca, ordem, total e mais pedidos no servidor; `core` com `SearchText`, `ProductPage`, repositório e a interface do histórico; o DS recebe textos prontos ("7 cafés"). |
| II. Cenas MVVM | OK. `search` e `catalog` com os cinco papéis; a ViewModel faz debounce com relógio injetado, sem `BuildContext`; a navegação (transição da barra, catálogo filtrado) fica no Coordinator. |
| III. DS fiel à prévia 04 | OK. A listagem segue o grupo 2 da prévia (linha de produto, chips de categoria); a animação e as telas novas não estão na prévia e usam os tokens e componentes do DS (cabeçalho da spec). |
| IV. Componentes = VM + Factory + Component | OK. `SearchBar` e `SearchHistoryList` com os três arquivos, exportados e no Sample App; `ProductListTile` reaproveitado da 006. |
| V. Servidor como única fonte | OK. Resultados, total e mais pedidos vêm do servidor; só o histórico é local (dado do aparelho, não de negócio). |
| VI. Contrato primeiro | OK. Fatia [search-1.2.0](contracts/search-1.2.0.md) e bateria antes do simulador, do servidor e do app; `GET` sem efeito colateral (regra 8). |
| VII. Simulações documentadas | OK. Nada novo simulado; o cálculo dos mais pedidos entra em `docs/SIMULACOES.md` junto da indicação da 006. |
| VIII. Segurança de mercado | OK. Portão de texto (1.5.0): research R11. Portão de acesso (1.6.0): research R12. O histórico fica no cofre do sistema no celular. |
| IX. Testabilidade | OK. Relógio do debounce, sorteio e histórico injetados; `MemorySearchHistory` nos testes. |
| X. Dependências mínimas | OK com a **emenda 2.1.1** (PATCH): o `flutter_secure_storage` da 2.1.0 também guarda o histórico (D-A). Nenhum pacote novo. A animação é `AnimationController`, sem pacote, catalogada em `docs/ASSETS.md`. |
| Moeda, Palmas, dados de demonstração | OK. "a partir de R$ X,XX"; sem dados novos no seed. |
| README prevalece | Sem divergência. O README e o `docs/ARQUITETURA.md` descrevem a busca filtrando a grade da Home e a barra com 4 abas; mudam na entrega, conforme FR-011 e FR-015 da spec aprovada. |

**Resultado**: aprovado, com a emenda PATCH 2.1.1 (decisão do dono).

## Project Structure

### Documentation (this feature)

```text
specs/031-busca-catalogo/
├── spec.md
├── plan.md              # este arquivo
├── research.md          # R1–R12 (decisão D-A do dono)
├── data-model.md        # migração 006_search, normalização, modelos, resultados esperados
├── quickstart.md        # 15 cenários na tela + comandos de teste
├── contracts/
│   └── search-1.2.0.md  # segunda fatia da 1.2.0
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
packages/api_contract/
├── openapi.yaml                          # 1.2.0: GET /catalog/products, GET /catalog/popular
└── lib/src/contract_suite.dart           # grupo "busca 1.2.0" (regras 1–8)

packages/core/lib/src/
├── search/search_text.dart               # SearchText.normalize (mesma tabela do servidor)
├── search/search_history_store.dart      # interface + MemorySearchHistory
├── models/models.dart                    # ProductPage
├── api/mock_api_client.dart (+ mock_*)   # rotas da busca no simulador
└── repositories/repositories.dart        # CatalogRepository.page / popular

packages/design_system/lib/src/
├── components/search_bar/                # homeTrigger e active, limite de 50
├── components/search_history_list/
└── animations/                           # StateAnimationId.searchBarRise + linha do tempo

server/
├── migrations/006_search.sql
├── lib/src/catalog/search_text.dart      # normalização (cópia testada pela mesma tabela)
├── lib/src/catalog/search_routes.dart    # GET /catalog/products, GET /catalog/popular
└── lib/src/seed/seed_base.dart           # preenche search_name e search_text

lib/
├── app/secure_search_history.dart        # flutter_secure_storage (nativo)
├── app/transitions/search_bar_rise_route.dart
├── app/app_dependencies.dart             # histórico por plataforma; limpar no logout
└── scenes/
    ├── home/        # barra vira botão; "Ver todos"; filtro → catálogo; 5 abas
    ├── search/      # nova (5 papéis)
    └── catalog/     # nova (5 papéis)

docs/  API.md, API_CHANGELOG.md, ASSETS.md (search_bar_rise), DESIGN_SYSTEM.md, ARQUITETURA.md,
       INTER_TELAS.md, SIMULACOES.md (mais pedidos)
README.md  funcionalidades (busca, catálogo, aba), tabela do contrato 1.2.0
```

**Structure Decision**: a mesma das ondas anteriores, sem pacote novo.

## Inter telas (004) desta spec

| Fluxo | Quando | Loading | Erro |
|---|---|---|---|
| Busca | cada termo | compacto no topo da lista | catálogo da 004; a volta da rede repete a busca |
| Busca | próxima página | compacto no fim da lista | compacto no fim, com "Tentar novamente" |
| Busca vazia | mais pedidos | compacto | nenhum: mostra só o histórico (ou nada) |
| Catálogo | abrir e trocar o filtro | compacto na lista | catálogo da 004 |

## Ordem de implementação (para o `/speckit-tasks`)

1. Contrato (segunda fatia da 1.2.0) + `docs/API.md` + `API_CHANGELOG.md` + bateria (falhando).
2. `SearchText` no `core` e no servidor, com a tabela de casos comum.
3. Simulador passando a bateria.
4. Servidor: migração, seed preenchendo as colunas, rotas; bateria e integração.
5. `core`: `ProductPage`, repositório, histórico.
6. DS: `SearchBar`, `SearchHistoryList`, linha do tempo `search_bar_rise` + Sample App + ASSETS.
7. App: transição, cenas `search` e `catalog`, Home (barra, "Ver todos", filtro, 5 abas),
   histórico por plataforma e limpeza no logout; testes.
8. Docs, README e linha do tempo.

## Complexity Tracking

Sem violações. A ampliação do uso do `flutter_secure_storage` é a emenda PATCH 2.1.1.
