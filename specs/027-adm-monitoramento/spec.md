# Feature Specification: Painel de ADM — Monitoramento (Status do Servidor e Dashboard)

**Feature Branch**: `027-adm-monitoramento` (sem branch git; diretório `specs/027-adm-monitoramento`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 7 (ADM) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Painel de status do servidor. Dashboard de lucros da empresa, com
cafés mais pedidos, mais bem avaliados e local de maior índice de usuários pedindo."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Como calcular o lucro? → A: **Custo por produto**, cadastrado no cardápio (025). O
  dashboard mostra faturamento, custo e lucro.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Dashboard de lucros (Priority: P1)

O ADM escolhe um período e vê faturamento, descontos, reembolsos, custo e lucro, com gráficos, e
os rankings de cafés mais pedidos e mais bem avaliados.

**Why this priority**: é o pedido principal do usuário para a visão da empresa.

**Independent Test**: com o seed de demonstração, abrir o período "Últimos 7 dias" e conferir os
valores contra a soma direta dos pedidos; conferir o top 5 de cafés mais pedidos.

**Acceptance Scenarios**:

1. **Given** o dashboard, **When** o ADM escolhe Hoje, 7 dias, 30 dias ou um intervalo, **Then**
   vê, em R$: **faturamento** (valor pago), **descontos** (cupons), **reembolsos**, **taxas
   retidas**, **custo** e **lucro** (FR-002), e o número de pedidos e o ticket médio.
2. **Given** o período, **When** o ADM olha o gráfico, **Then** vê faturamento e lucro por dia (ou
   por hora, no "Hoje").
3. **Given** o ranking **mais pedidos**, **When** aparece, **Then** lista os 10 cafés com mais
   unidades vendidas no período (pedidos não cancelados antes do preparo), com unidades e
   faturamento.
4. **Given** o ranking **mais bem avaliados**, **When** aparece, **Then** lista os 10 cafés com a
   maior média, só com avaliações visíveis (026) e no mínimo **3 avaliações**.
5. **Given** um período sem pedidos, **When** o dashboard abre, **Then** mostra zeros e "Nenhum
   pedido neste período." sem erro.

---

### User Story 2 - Onde estão os clientes que mais pedem (Priority: P2)

O dashboard mostra os **bairros de Palmas-TO** com mais pedidos de entrega no período, em lista e
no mapa (008), e a parte de pedidos de retirada.

**Why this priority**: pedido explícito do usuário ("local de maior índice de usuários pedindo").

**Independent Test**: com o seed, ver o top 5 de bairros com número de pedidos e clientes
diferentes, e o mapa com a intensidade por bairro.

**Acceptance Scenarios**:

1. **Given** o período, **When** o ADM abre "Regiões", **Then** vê os bairros ordenados por número
   de pedidos de entrega, com o número de clientes diferentes e o faturamento de cada um.
2. **Given** a lista, **When** o ADM toca em "Ver no mapa", **Then** vê o mapa de Palmas (008) com
   a intensidade por bairro (mais escuro = mais pedidos), sem pontos de endereços individuais.
3. **Given** pedidos de retirada, **When** a lista aparece, **Then** eles ficam numa linha
   separada "Retirada na loja".

---

### User Story 3 - Status do servidor (Priority: P2)

O ADM vê se o servidor e os serviços de que o app depende estão funcionando.

**Why this priority**: ajuda a explicar falhas na apresentação e no suporte; vem depois das
telas de negócio.

**Independent Test**: abrir o Status com tudo no ar (tudo verde); desligar o serviço de CEP de
demonstração e ver "Usando plano B" em amarelo; ver os erros das últimas 24 horas.

**Acceptance Scenarios**:

1. **Given** a tela de status, **When** abre, **Then** mostra, cada um com verde (ok), amarelo
   (lento ou no plano B) ou vermelho (fora): servidor, banco de dados, serviço de mapa (008),
   serviço de CEP (014) e os simulados (banco de pagamento, Pix, emissor da NFC-e, envio de
   e-mail).
2. **Given** a tela, **When** o ADM olha os números, **Then** vê tempo de resposta médio, pedidos
   por minuto, ligado desde, versão do servidor e do contrato e o tamanho da fila de análise
   humana.
3. **Given** "Erros nas últimas 24 horas", **When** o ADM abre, **Then** vê a contagem por código
   de erro do contrato (001), sem dados pessoais.
4. **Given** a tela aberta, **When** passam 30 segundos, **Then** ela se atualiza sozinha.

### Edge Cases

- Pedido cancelado antes do preparo: não entra no custo nem em "mais pedidos"; o reembolso entra
  em "reembolsos".
- Pedido cancelado depois do preparo: o custo dos produtos entra (o café foi feito) e a taxa
  retida entra em "taxas retidas".
- Produto sem custo cadastrado (dados antigos): conta como custo zero e o dashboard avisa
  "N produtos sem custo: o lucro pode estar maior que o real.".
- Cliente que excluiu a conta (021): os pedidos anonimizados continuam nos totais e nas regiões.
- Bairro desconhecido (endereço sem bairro): entra como "Outros".
- O próprio servidor fora do ar: o app mostra a inter tela de fora do ar da 004, não a tela de
  status.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O dashboard MUST ter os períodos Hoje, 7 dias, 30 dias e intervalo personalizado
  (até 1 ano), no fuso de Palmas-TO, com os valores sempre em R$.
- **FR-002**: Os valores MUST seguir: **faturamento** = valor pago dos pedidos aprovados;
  **reembolsos** = valores devolvidos (017, 016, 025); **custo** = custo (025) dos produtos e
  adicionais dos pedidos não cancelados antes do preparo, com o custo do momento da venda;
  **lucro** = faturamento − reembolsos − custo. Descontos e taxas retidas aparecem separados,
  para explicar o número.
- **FR-003**: O ranking de mais pedidos MUST usar unidades vendidas (top 10); o de mais bem
  avaliados MUST usar a média das avaliações visíveis, com no mínimo 3 avaliações (top 10).
- **FR-004**: As regiões MUST ser agregadas por **bairro** (do endereço do pedido, 014), com
  número de pedidos, clientes diferentes e faturamento, e o mapa MUST mostrar só a intensidade
  por bairro, nunca endereços individuais (LGPD, 021).
- **FR-005**: A tela de status MUST mostrar os itens da US3 com verde, amarelo e vermelho,
  atualizar a cada 30 segundos e guardar o histórico das últimas 24 horas.
- **FR-006**: Os cálculos MUST ser feitos **pelo servidor** (constitution, princípio V); o app só
  exibe.
- **FR-007**: Os gráficos MUST seguir os tokens do Design System e os temas claro e escuro, com
  os números também em texto (não só cor), para leitura sem depender da cor.
- **FR-008**: Loading e erros MUST seguir a 004 (catálogo ajustado).
- **FR-009** (segurança de texto — **verificar no `/speckit-plan`**, portão da constitution
  1.5.0): as datas do intervalo personalizado e os filtros MUST ser validados no servidor e
  usados só em consultas parametrizadas; nomes de cafés e bairros MUST ser exibidos sempre como
  texto. O plano MUST listar os testes com textos maliciosos (009).

### Key Entities

- **Resumo do período**: faturamento, descontos, reembolsos, taxas retidas, custo, lucro,
  pedidos, ticket médio.
- **Ranking**: café, unidades ou média, número de avaliações, faturamento.
- **Região**: bairro, pedidos, clientes diferentes, faturamento.
- **Situação de serviço**: nome, cor, tempo de resposta, última verificação, histórico de 24 h.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Em 100% dos testes, os valores do dashboard batem ao centavo com a soma direta dos
  pedidos do período.
- **SC-002**: O dashboard de 30 dias abre em até 3 segundos com o seed de demonstração.
- **SC-003**: 0 endereços individuais ou dados pessoais aparecem no dashboard e no status.
- **SC-004**: Uma falha num serviço aparece na tela de status em até 60 segundos.

## Assumptions

- Depende da 024 (acesso), da 025 (custos), da 006 e da 019 (avaliações), da 026 (moderação), da
  007, da 016 e da 017 (pedidos e reembolsos), da 008 (mapa), da 014 (bairros) e da 002
  (servidor e detecção de fora do ar).
- O seed (002) MUST trazer pedidos de demonstração espalhados por alguns bairros de Palmas e por
  30 dias, com custos, para o dashboard ter o que mostrar.
- Exportar relatórios (planilha, PDF) e alertas automáticos ao ADM ficam **fora do escopo**.
- O gráfico usa só as dependências já permitidas; se o plano precisar de um pacote de gráficos,
  é uma exceção ao princípio X a perguntar.
