# Feature Specification: Busca de Produtos e Catálogo Filtrado por Tipo

**Feature Branch**: `031-busca-catalogo` (sem branch git; diretório `specs/031-busca-catalogo`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 3, depois da 006 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 2 (catálogo); a animação da barra e as telas novas não aparecem
na prévia e usam os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Sistema de busca: ao apertar na barra de pesquisa, roda uma animação
da barra subindo ao topo e exibindo a pesquisa, adicionando assim uma tela de listagem de produtos.
Junto desta, uma tela de catálogo que possa ser filtrada por tipo."

## Clarifications

### Session 2026-12-02

- Q: O que é o "tipo" do filtro do catálogo? → A: a **categoria do café** do servidor (Machiato,
  Latte, Americano…), cadastrada pelo ADM na 025.
- Q: Por onde se chega ao catálogo? → A: pelos quatro caminhos: botão de filtro da Home, "Ver
  todos" na Home, "Ver catálogo" da busca e uma **aba nova "Catálogo"** na barra inferior.
- Q: Em que onda entra? → A: **onda 3**, depois da 006.

### Session 2026-12-03

- Q: Onde guardar o histórico de buscas no aparelho? → A: **D-A**: no `flutter_secure_storage`
  (o mesmo pacote do lembrete da conta, 005) no Android e no iOS; na web, só em memória (some ao
  fechar a aba). Ampliar o uso do pacote é a emenda PATCH 2.1.1 da constitution.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Abrir a busca com a barra subindo (Priority: P1)

Na Home, o cliente toca na barra de pesquisa. A barra **sobe do lugar dela até o topo da tela**,
enquanto o resto da Home some por baixo, e a tela de busca aparece com o teclado aberto e o cursor
na barra. O cliente digita e vê a **lista de produtos** que combinam com o termo.

**Why this priority**: é o pedido central: hoje a busca só filtra a grade da Home, sem uma tela
própria de resultados.

**Independent Test**: tocar na barra da Home e conferir que a barra chega ao topo em uma animação
contínua, que o teclado abre e que digitar "latte" lista só os produtos com "latte".

**Acceptance Scenarios**:

1. **Given** a Home aberta, **When** o cliente toca na barra de pesquisa, **Then** a barra sobe até
   o topo em uma animação contínua de 300 a 450 ms e a tela de busca abre com o teclado e o cursor
   na barra.
2. **Given** a tela de busca, **When** o cliente digita "lat", **Then** depois de uma pausa curta na
   digitação aparece a lista de produtos cujo nome, descrição ou grão contém o termo, sem
   diferenciar maiúsculas, minúsculas e acentos ("cafe" acha "Café").
3. **Given** a tela de busca, **When** o cliente toca em voltar (ou no "×" com o campo vazio),
   **Then** a barra desce de volta ao lugar dela na Home, com a mesma animação ao contrário.
4. **Given** o aparelho com "reduzir movimento" ligado, **When** o cliente toca na barra, **Then** a
   tela de busca abre sem a animação de subida (troca direta).

---

### User Story 2 - Listagem de produtos (resultado da busca) (Priority: P1)

A lista mostra cada produto encontrado com a foto (ou o café visto de cima), nome, descrição curta,
nota e preço a partir do tamanho P, em reais, e o botão de adicionar. Tocar num produto abre os
detalhes; tocar no "+" põe no carrinho.

**Why this priority**: sem a listagem, a busca não tem o que mostrar.

**Independent Test**: buscar um termo que existe e um que não existe; conferir a lista, o "nenhum
café encontrado" e a abertura dos detalhes.

**Acceptance Scenarios**:

1. **Given** um termo com resultados, **When** a lista aparece, **Then** cada item mostra foto,
   nome, descrição curta, nota e "a partir de R$ X,XX", e os mais relevantes vêm primeiro (nome
   que começa com o termo, depois nome que contém, depois descrição ou grão).
2. **Given** um termo sem resultados, **When** a busca termina, **Then** aparece a tela vazia
   "Nenhum café encontrado" com a sugestão "Tente outro nome ou veja o catálogo" e o botão
   **"Ver catálogo"**.
3. **Given** um produto indisponível no resultado, **When** a lista aparece, **Then** ele aparece
   marcado como "Indisponível", sem o botão de adicionar.
4. **Given** a tela de busca com o campo vazio, **When** ela abre, **Then** mostra as **últimas 5
   buscas** do cliente neste aparelho (com "Limpar") e, sem histórico, os cafés mais pedidos.
5. **Given** mais de 20 resultados, **When** o cliente rola até o fim, **Then** os próximos 20
   carregam com o loading compacto no fim da lista.

---

### User Story 3 - Catálogo filtrado por tipo (Priority: P2)

O cliente abre a tela de **catálogo**, que mostra todos os cafés e pode ser filtrada por **tipo**.
Ele toca num tipo e a lista mostra só os cafés daquele tipo; toca em "Todos" e volta a ver tudo.

**Why this priority**: completa a busca para quem não sabe o nome do café e quer navegar.

**Independent Test**: abrir o catálogo, filtrar por um tipo e conferir que só aparecem cafés
daquele tipo, com o total de itens.

**Acceptance Scenarios**:

1. **Given** o catálogo aberto, **When** ele carrega, **Then** mostra todos os cafés com "Todos"
   selecionado e o total ("12 cafés").
2. **Given** o catálogo, **When** o cliente toca numa **categoria** (o "tipo" é a categoria do café: Machiato, Latte,
   Americano…), **Then** a lista mostra só os cafés desse tipo, e o total é atualizado.
3. **Given** um filtro ativo, **When** o cliente toca em "Todos", **Then** a lista volta a mostrar
   todos os cafés.
4. **Given** o catálogo, **When** o cliente quer abri-lo, **Then** ele o acessa por quatro caminhos: o botão de filtro da Home,
   o "Ver todos" ao lado das categorias da Home, o "Ver catálogo" da busca (vazia ou sem resultado)
   e a aba nova **"Catálogo"** na barra inferior.
5. **Given** um tipo sem cafés disponíveis, **When** o cliente o seleciona, **Then** aparece a tela
   vazia "Nenhum café deste tipo no momento" com "Ver todos".

---

### Edge Cases

- Termo só com espaços: tratado como vazio (mostra o histórico, não busca).
- Termo com mais de 50 caracteres: o campo não aceita mais que 50; o servidor recusa acima disso.
- Termo com `%`, `_`, aspas, `<script>` ou quebras de linha: tratado como texto comum, nunca como
  comando; aparece na tela sempre como texto.
- O cliente digita rápido: só a busca mais nova mostra resultado (as respostas antigas são
  descartadas).
- Sem internet ou servidor fora do ar durante a busca: as inter telas da 004 (sem internet, fora do
  ar); a volta da rede repete a busca sozinha, por ser uma leitura.
- O cliente sai da busca no meio da animação: a animação termina ou volta de onde está, sem pular.
- Produto que ficou indisponível entre a busca e o toque: os detalhes mostram o copo vazio da 004.
- Tipo removido pelo ADM (025) com o catálogo aberto: o filtro some na próxima carga e a lista
  volta para "Todos".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Tocar na barra de pesquisa da Home MUST abrir uma **tela de busca** própria, com a
  barra subindo do lugar dela até o topo em uma animação contínua de 300 a 450 ms, e o teclado
  aberto ao terminar. Voltar MUST fazer a animação ao contrário. A animação (`search_bar_rise`) MUST ter uma linha do
  tempo de marcos (012 FR-014), para o som da onda 8, e MUST respeitar "reduzir movimento".
- **FR-002**: A animação da barra MUST ser exceção à 013 (bônus), como as transições especiais da
  003: ela é obrigatória nesta spec, e a 013 MUST NOT trocá-la.
- **FR-003**: A busca MUST procurar no nome, na descrição e no grão dos produtos, sem diferenciar
  maiúsculas, minúsculas e acentos, e MUST começar depois de uma pausa de 300 ms na digitação e
  com pelo menos 2 caracteres.
- **FR-004**: A ordem dos resultados MUST ser: nome que começa com o termo, nome que contém o
  termo, depois descrição ou grão; empates por nota e depois por nome.
- **FR-005**: A **tela de listagem de produtos** MUST mostrar, por item, foto (ou o café desenhado visto de cima),
  nome, descrição curta, nota, preço "a partir de" em reais (R$) e o botão de adicionar; produtos
  indisponíveis MUST aparecer como "Indisponível", sem adicionar. Tocar no item MUST abrir os
  detalhes (006).
- **FR-006**: A listagem MUST ser paginada de 20 em 20, com o loading compacto da 004 no fim da
  lista; o loading da busca MUST ser o compacto, nunca o de tela inteira.
- **FR-007**: Sem resultados, MUST aparecer a tela vazia "Nenhum café encontrado" com o botão
  "Ver catálogo".
- **FR-008**: Com o campo vazio, a tela de busca MUST mostrar as últimas 5 buscas feitas neste
  aparelho (com "Limpar") ou, sem histórico, os cafés mais pedidos calculados pelo servidor.
- **FR-009**: A **tela de catálogo** MUST listar todos os cafés, com os filtros de tipo no topo
  ("Todos" + um por tipo, vindos do servidor), o total de itens e a mesma apresentação de item da
  listagem (FR-005).
- **FR-010**: Escolher um tipo MUST mostrar só os cafés daquele tipo, com o loading compacto na
  lista; "Todos" MUST desfazer o filtro.
- **FR-011**: O catálogo MUST ser aberto por: o botão de filtro da Home (que deixa de mostrar
  "Filtros avançados chegam na próxima versão"), o "Ver todos" ao lado das categorias da Home, o
  "Ver catálogo" da busca e a aba **"Catálogo"** na barra inferior, que passa a ter Home,
  Catálogo, Favoritos, Sacola e Notificações. Aberto pelo "Ver todos" com uma categoria escolhida
  na Home, o catálogo MUST já abrir filtrado por ela.
- **FR-012**: A busca e o filtro MUST vir do servidor por rota do contrato (001), com o termo, o
  tipo e a página; o contrato MUST entrar primeiro (regra 2 do ONDAS).
- **FR-013** (segurança de texto, constitution 1.5.0): o termo da busca MUST ser tratado como dado
  não confiável: limite de 50 caracteres validado no servidor, curingas (`%`, `_`) como texto
  comum, consulta sempre parametrizada, termo exibido só como texto e testes com textos maliciosos
  na esteira (009). Vale também o FR-011 da 006.
- **FR-014**: Os erros da busca e do catálogo MUST usar o catálogo da 004 (sem internet, fora do
  ar, sessão expirada); a volta da rede MUST repetir sozinha a última busca ou filtro.
- **FR-015**: A grade da Home MUST deixar de filtrar pela busca digitada: a busca passa a ser só na
  tela de busca. As categorias da Home (006) continuam filtrando a grade da Home.

### Key Entities

- **Termo de busca**: texto digitado (2 a 50 caracteres), normalizado sem acentos e em minúsculas.
- **Resultado da busca**: lista paginada de produtos (resumo: id, nome, descrição curta, nota,
  preço a partir de, disponível, foto) com o total.
- **Tipo**: a **categoria** do café (id, nome, ordem), a mesma da Home e do ADM (025).
- **Histórico de buscas**: últimas 5 buscas, só no aparelho, apagáveis pelo cliente.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A barra chega ao topo e o teclado abre em até 450 ms depois do toque.
- **SC-002**: Em 95% das buscas, o resultado aparece em até 1 s depois da pausa na digitação.
- **SC-003**: Um cliente encontra um café pelo nome em até 10 s, a partir da Home.
- **SC-004**: Filtrar o catálogo por tipo mostra só cafés daquele tipo em 100% dos testes.
- **SC-005**: Nenhum texto malicioso da esteira (009) altera a consulta ou aparece como código.

## Assumptions

- "Tipo" = categoria do servidor (decisão do dono); os tipos seguem o que o ADM (025) cadastrar.
- O histórico de buscas fica só no aparelho (não vai ao servidor) e some com "Sair"; no celular
  ele sobrevive ao fechar o app, na web dura só enquanto a aba está aberta (D-A).
- Os cafés mais pedidos da busca vazia usam o mesmo cálculo da indicação do dia (006 FR-009).
- O som da animação da barra entra na onda 8 (012), pelos marcos da FR-001.
- Busca por voz, filtros de preço e ordenação escolhida pelo cliente ficam fora do escopo.
