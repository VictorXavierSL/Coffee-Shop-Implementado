# Feature Specification: Painel de ADM — Operação (Cardápio, Promoções, Taxas e Revisões)

**Feature Branch**: `025-adm-operacao` (sem branch git; diretório `specs/025-adm-operacao`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 7 (ADM) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Cadastro de cardápio: local para o ADM cadastrar os produtos e
editar. Tela de promoções: definir quais produtos estão em promoção e quais são os cupons e quais
produtos são compatíveis (sendo por tipo, tamanho e produto específico). Tela de avaliar a
necessidade de revisão, onde o ADM confirma os pedidos com divergências. Tela de configurar os
preços de taxas de recusa e taxa de entrega."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Como calcular o lucro do dashboard (027)? → A: **Custo por produto.** O cardápio guarda o
  **custo** de cada tamanho e de cada adicional.
- Q: O que é a "taxa de recusa"? → A: **A taxa de cancelamento da 017** (hoje fixa em 10% dos
  produtos depois do preparo) passa a ser **configurável** pelo ADM, com padrão de 10%. Pedidos
  recusados, cliente ausente ou que não atendeu (016) seguem a mesma regra. A **taxa de entrega**
  também é configurável.
- Q: Compatibilidade de cupons? → A: Por **tipo** (categoria), por **tamanho** (P/M/G) e por
  **produto específico**, combináveis. Amplia a 022, que só tinha "cafés participantes".

### Session 2026-12-03 (plan da onda 7, divergência com o README)

- Q: A spec dizia "taxa de entrega única para toda Palmas", mas o README (onda 5, 008 A-3) diz que a
  taxa é **pela distância** (R$ 5,00 até 3 km, + R$ 1,00 por km, teto R$ 15,00). O que o ADM
  configura? → A: **Os 3 valores da distância**: base até 3 km, valor por km e teto. A regra da
  distância continua; a taxa única sai da spec.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Cadastro de cardápio (Priority: P1)

O ADM cadastra e edita produtos: nome, descrição, foto, tipo (categoria), grão, índices de sabor,
tamanhos com ml, preço e custo, se aceita leite, quais adicionais aceita e se está disponível.
Também mantém as categorias e a lista de adicionais.

**Why this priority**: o cardápio é a base das vendas, das promoções e do lucro.

**Independent Test**: cadastrar um café novo com 3 tamanhos e 2 adicionais, ver o café na Home
do cliente; marcá-lo como indisponível e ver "café indisponível" (003) nos detalhes.

**Acceptance Scenarios**:

1. **Given** "Novo produto", **When** o ADM preenche os campos obrigatórios (nome, tipo, ao menos
   um tamanho com ml, preço e custo) e salva, **Then** o produto aparece no catálogo do cliente
   (006).
2. **Given** um produto, **When** o ADM muda o preço, **Then** o novo preço vale para carrinhos e
   pedidos novos, e os pedidos já pagos mantêm o preço da compra (016, FR-008).
3. **Given** um produto, **When** o ADM marca "Indisponível", **Then** o cliente vê o estado
   "café indisponível" e não consegue adicioná-lo; o carrinho que já o tinha recebe o aviso.
4. **Given** um produto já vendido, **When** o ADM tenta excluir, **Then** só é possível
   **arquivar** (some do catálogo, mas os pedidos antigos continuam com ele).
5. **Given** a lista de adicionais (023), **When** o ADM cria ou edita um adicional (nome, preço,
   custo, limite, disponível), **Then** ele pode ser ligado aos produtos.

---

### User Story 2 - Promoções e cupons (Priority: P1)

O ADM cria e edita as promoções (banner, título, regra, validade, destaque) e os cupons da 022
(código, tipo e valor do desconto, valor mínimo, validade, limite por conta), e define com que
produtos cada cupom é compatível: por tipo, por tamanho e por produto específico.

**Why this priority**: a 022 já existe para o cliente; sem esta tela, os cupons só vêm do seed.

**Independent Test**: criar o cupom `GRANDE15` (15% só no tamanho G dos cafés do tipo "Gelados"),
ligá-lo a uma promoção nova, ver a promoção no app do cliente e aplicar o cupom num carrinho com
um gelado G (aceito) e um gelado M (recusado: "Nenhum café do carrinho participa deste cupom.").

**Acceptance Scenarios**:

1. **Given** "Novo cupom", **When** o ADM salva, **Then** o código fica único (sem diferença entre
   maiúsculas e minúsculas) e segue as regras da 022 (FR-003).
2. **Given** a compatibilidade, **When** o ADM marca tipos, tamanhos e produtos, **Then** um item
   do carrinho participa se atender a **todas** as restrições marcadas (ex.: tipo "Gelados" **e**
   tamanho G); sem nenhuma marcada, vale para todos.
3. **Given** uma promoção, **When** o ADM define imagem, título, regra, período, ordem de destaque
   e o cupom ligado, **Then** ela aparece na tela de Promoções (022) e no banner da Home quando
   for a primeira em destaque.
4. **Given** um cupom já usado em pedidos, **When** o ADM o edita, **Then** só pode encerrar a
   validade ou mudar textos; desconto e compatibilidade ficam travados (para não mudar pedidos
   pagos); para mudar, cria outro cupom.
5. **Given** a lista de cupons, **When** o ADM abre um cupom, **Then** vê quantas vezes foi usado
   e o total de desconto concedido.

---

### User Story 3 - Configurar taxas (Priority: P2)

O ADM define a **taxa de entrega pela distância** (base até 3 km, valor por km e teto, em R$) e a **taxa de cancelamento depois do preparo** (% dos
produtos, padrão 10%), que vale também para recusa e ausência (016).

**Why this priority**: tira os valores fixos das specs 007, 016 e 017 e os põe na mão da loja.

**Independent Test**: mudar a base da entrega para R$ 7,00 e a de cancelamento para 15%; fazer
um pedido novo até 3 km e ver R$ 7,00 no resumo e "15%" no aviso de cancelamento (017); um pedido feito
antes continua com os valores antigos.

**Acceptance Scenarios**:

1. **Given** a tela de taxas, **When** o ADM salva valores válidos (base, por km e teto da entrega de R$ 0,00 a R$ 50,00, teto ≥ base;
   cancelamento de 0% a 50%) e confirma a senha, **Then** os valores valem para pedidos novos.
2. **Given** um pedido já pago, **When** as taxas mudam, **Then** o pedido mantém as taxas do
   momento da compra (no resumo, no reembolso e nos documentos da 018).
3. **Given** a tela, **When** o ADM abre, **Then** vê os valores atuais, quem mudou por último e
   quando (do registro da 024).

---

### User Story 4 - Revisão de pedidos (análise humana) (Priority: P1)

O ADM abre a fila de **análise humana** da 016 (FR-028), na ordem de prioridade, vê o histórico
de confirmações de cada pedido e decide.

**Why this priority**: a 016 criou a fila e deixou o painel "a definir"; sem a decisão humana,
pedidos com divergência ficam parados.

**Independent Test**: criar uma divergência pelas operações de demonstração (cliente "Recebi meu
café", entregador "não entregue"); abri-la na fila, decidir "Entrega confirmada" com uma nota e
ver o pedido concluído; criar outra e decidir "Não entregue" e ver o cancelamento com estorno
integral.

**Acceptance Scenarios**:

1. **Given** a fila, **When** o ADM abre, **Then** vê os pedidos na ordem: 1 divergência, 2 não
   recebido (ausente, não atendeu, recusado), 3 aguardando confirmação; dentro de cada grupo, o
   mais antigo primeiro.
2. **Given** um pedido da fila, **When** o ADM abre, **Then** vê itens, valores, endereço, a
   linha do tempo das etapas e as marcações do cliente e do entregador com data e hora.
3. **Given** uma **divergência**, **When** o ADM decide, **Then** escolhe "Entrega confirmada"
   (pedido concluído) ou "Não entregue" (pedido cancelado com **estorno integral**, inclusive a
   taxa de entrega, por ser falha da loja), sempre com uma nota.
4. **Given** um **não recebido**, **When** o ADM revisa, **Then**: se for **recusado** (já cancelado),
   escolhe "Manter cancelamento" (regra da 017 com a taxa configurada) ou "Estornar tudo" (devolve
   também a taxa retida e a de entrega); se for **cliente ausente** (028, pedido ainda não
   cancelado), escolhe "Aguardar nova tentativa", "Confirmar entrega", "Cancelar com reembolso"
   (regra da 017) ou "Estornar tudo". Sempre com nota; a decisão do ADM prevalece sobre a marcação
   do entregador.
5. **Given** um **aguardando confirmação**, **When** o ADM revisa, **Then** pode "Concluir agora"
   (antecipa o prazo de 1 hora da 016) com nota.
6. **Given** uma decisão, **When** ela é salva, **Then** o pedido sai da fila, o cliente vê só o
   resultado final (nunca a marcação escondida do entregador, 016 FR-025) e recebe a notificação
   correspondente (020).

### Edge Cases

- Dois ADM decidindo o mesmo pedido: vale a primeira decisão; o segundo vê "Este pedido já foi
  revisado por <ADM> às HH:MM.".
- O prazo de 1 hora da 016 vence com o pedido aberto pelo ADM: a regra automática vale e a tela
  avisa que o pedido saiu da fila.
- Produto em promoção arquivado: o cupom continua, mas deixa de ter aquele produto compatível;
  a tela avisa se o cupom ficar sem nenhum produto.
- Foto do produto inválida ou grande demais: mesma regra da foto de perfil (004).
- Preço ou custo zero ou negativo: recusado; custo maior que o preço: permitido, com aviso
  "Este tamanho dá prejuízo.".
- Adicional indisponível: some dos detalhes do cliente e sai dos carrinhos com o aviso da 023.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O cardápio MUST permitir criar, editar, marcar indisponível e **arquivar**
  produtos; produtos já vendidos MUST NOT ser excluídos.
- **FR-002**: O produto MUST ter: nome, descrição, foto, tipo (categoria), grão (006), índices de
  sabor (006), tamanhos P/M/G com ml, **preço** e **custo** em R$, se aceita leite e quais
  adicionais aceita (023), disponível ou não. Categorias e adicionais (com preço, **custo**,
  limite e disponibilidade) MUST ter cadastro próprio.
- **FR-003**: Mudanças no cardápio MUST valer para carrinhos e pedidos novos; pedidos pagos MUST
  manter os valores do momento da compra.
- **FR-004**: Promoções e cupons da 022 MUST ser criados e editados aqui; a compatibilidade do
  cupom MUST aceitar **tipos**, **tamanhos** e **produtos específicos**, combinados por "e"
  (sem restrição marcada = todos). Cupom já usado MUST ter desconto e compatibilidade travados.
- **FR-005** (ajustada 2026-12-03): A tela de taxas MUST definir a **taxa de entrega pela distância**
  (base até 3 km, valor por km e teto; cada um de R$ 0,00 a R$ 50,00, teto ≥ base) e a **taxa
  de cancelamento depois do preparo** (0% a 50%, padrão 10%), que substitui o valor fixo da 017
  (FR-006) e vale para recusa e ausência (016, FR-026 e FR-027). Cada pedido MUST guardar as taxas
  do momento da compra.
- **FR-006**: Os textos que mostram as taxas ao cliente (aviso antes de "Fazer pedido" e
  políticas da 017, resumo da 007) MUST usar os valores configurados.
- **FR-007**: A fila de revisão MUST mostrar a fila da 016 (FR-028) na ordem de prioridade, e as
  decisões MUST ser as da US4, sempre com nota (até 250 caracteres), registradas na auditoria
  (024) e aplicadas uma vez só (a primeira decisão vale).
- **FR-008**: Estornos decididos pelo ADM MUST usar o fluxo de estorno da 007 (idempotente).
- **FR-008a** (029): O detalhe de um pedido na fila de revisão MUST ter o atalho "Ver chat do
  pedido" (só leitura, registrado na auditoria).
- **FR-009**: Ações de taxa MUST pedir a senha do ADM de novo (024, FR-008).
- **FR-010**: Loading e erros MUST seguir a 004 (catálogo ajustado).
- **FR-011** (segurança de texto — **verificar no `/speckit-plan`**, portão da constitution
  1.5.0): nome, descrição, regra de promoção, título, código de cupom e nota de revisão são texto
  vindo de fora e MUST ser validados no servidor (tamanho, caracteres), gravados só por
  consulta parametrizada e exibidos sempre como texto no app do cliente, no ADM e nos documentos
  da 018 (codificados no PDF e no XML). A foto do produto MUST ser conferida como imagem de
  verdade (tipo e tamanho). O plano MUST listar os testes com textos maliciosos (009).

### Key Entities

- **Produto** (amplia a 006): + custo por tamanho, tipo, situação (ativo, indisponível,
  arquivado).
- **Categoria (tipo)**: nome, ordem.
- **Adicional** (amplia a 023): + custo.
- **Compatibilidade do cupom** (amplia a 022): tipos, tamanhos e produtos.
- **Configuração de taxas**: taxa de entrega (R$), taxa de cancelamento (%), quem mudou, quando.
- **Decisão de revisão**: pedido, grupo da fila, decisão, nota, ADM, data e hora.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Um produto novo aparece no catálogo do cliente em até 10 segundos depois de salvo.
- **SC-002**: 100% dos pedidos pagos mantêm preços e taxas da compra depois de mudanças no
  cardápio ou nas taxas.
- **SC-003**: Em 100% dos testes de compatibilidade (tipo, tamanho, produto e combinações), o
  cupom aceita e recusa os mesmos itens que a regra manda.
- **SC-004**: 0 pedidos com duas decisões de revisão; 0 marcações escondidas do entregador
  mostradas ao cliente.
- **SC-005**: Um pedido da fila é decidido em no máximo 3 toques a partir do painel de início.

## Assumptions

- Depende da 024 (acesso e auditoria), da 006 e da 023 (produto e adicionais), da 022 (cupons),
  da 007, da 016 e da 017 (pedido, fila e reembolso), da 018 (documentos) e da 020 (notificações).
- ~~Taxa de entrega única para toda Palmas-TO~~ → taxa pela distância da 008, com os 3 valores
  configuráveis (decisão do dono, 2026-12-03).
- O seed (002) continua trazendo o cardápio, os cupons e as taxas iniciais (R$ de entrega atual e
  10%), agora com custos de demonstração.
- A foto do produto usa a mesma escolha de imagem já liberada para a foto de perfil (princípio X).
