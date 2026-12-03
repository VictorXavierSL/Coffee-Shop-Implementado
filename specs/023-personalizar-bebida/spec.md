# Feature Specification: Personalizar a Bebida (Açúcar, Leite, Adicionais e Observação)

**Feature Branch**: `023-personalizar-bebida` (sem branch git; diretório `specs/023-personalizar-bebida`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 4 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Personalizar a bebida. Açúcar, tipo de leite e adicionais no
detalhe do produto (a 006 só tem tamanho e ml)."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Quais opções entram? → A: **Açúcar**, **tipo de leite**, **adicionais** e **observação
  livre** (texto curto).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Escolher açúcar e leite (Priority: P1)

Nos detalhes do café (006), abaixo dos tamanhos, o cliente escolhe o **açúcar** e, nos cafés com
leite, o **tipo de leite**. O preço mostrado já inclui o que custa a mais.

**Why this priority**: é o ajuste mais pedido em cafeteria e o pedido central do usuário.

**Independent Test**: abrir um cappuccino, escolher "Pouco açúcar" e "Leite de aveia" e ver o
preço subir pelo valor do leite vegetal; adicionar ao carrinho e ver as escolhas na linha do
item.

**Acceptance Scenarios**:

1. **Given** os detalhes de um café, **When** a tela abre, **Then** o açúcar vem em "Normal" e o
   leite (se houver) em "Integral", que são os padrões.
2. **Given** a seção de açúcar, **When** o cliente escolhe, **Then** pode marcar uma só opção:
   Sem açúcar, Pouco, Normal, Muito ou Adoçante; nenhuma muda o preço.
3. **Given** um café com leite, **When** o cliente escolhe o leite, **Then** pode marcar uma só
   opção: Integral, Desnatado, Sem lactose, Aveia ou Amêndoa; os vegetais mostram "+ R$ X" e o
   preço do item muda.
4. **Given** um café sem leite (ex.: espresso), **When** a tela abre, **Then** a seção de leite
   não aparece.

---

### User Story 2 - Adicionais (Priority: P1)

O cliente adiciona extras com quantidade: dose extra de espresso, chantilly, calda de caramelo,
calda de chocolate e canela, cada um com preço próprio e limite.

**Why this priority**: é o que muda o preço; precisa estar no mesmo cálculo do carrinho.

**Independent Test**: num latte M, adicionar 2 doses extras e 1 chantilly, ver o preço somar
os três extras, tentar uma 3ª dose e ver o "+" desativado.

**Acceptance Scenarios**:

1. **Given** a seção de adicionais, **When** o cliente toca em "+" num adicional, **Then** a
   quantidade sobe e o preço do item soma o valor do adicional.
2. **Given** um adicional no limite (ex.: 2 doses extras), **When** o cliente olha o "+",
   **Then** ele está desativado, com a dica "Máximo 2".
3. **Given** um café que não aceita certo adicional, **When** a tela abre, **Then** esse
   adicional não aparece.
4. **Given** adicionais escolhidos, **When** o cliente troca o tamanho, **Then** as escolhas são
   mantidas e o preço é recalculado.

---

### User Story 3 - Observação e itens personalizados no carrinho (Priority: P2)

O cliente pode escrever uma observação curta (ex.: "bem quente"). No carrinho, o mesmo café com
personalizações diferentes vira linhas separadas, e cada linha pode ser editada.

**Why this priority**: completa o pedido sem mudar o preço; vem depois das opções que custam.

**Independent Test**: adicionar dois lattes M, um normal e um com leite de aveia e "bem
quente"; ver duas linhas no carrinho com o resumo das escolhas; editar a segunda, voltar ao
carrinho e ver a mudança; pagar e ver as escolhas no detalhamento (016) e no comprovante (018).

**Acceptance Scenarios**:

1. **Given** o campo "Observação (opcional)", **When** o cliente digita, **Then** vê o contador
   "N/100" e não consegue passar de 100 caracteres.
2. **Given** o mesmo café e tamanho com personalizações iguais, **When** o cliente adiciona de
   novo, **Then** a quantidade da linha sobe; com personalizações diferentes, **Then** surge uma
   linha nova.
3. **Given** uma linha personalizada no carrinho, **When** o cliente toca em "Editar", **Then**
   abre os detalhes com as escolhas daquela linha e "Salvar alterações" atualiza a linha.
4. **Given** um pedido pago, **When** o cliente ou a loja veem o pedido (016, 018), **Then** cada
   item mostra o resumo, ex.: "Latte M · Aveia · Pouco açúcar · +2 doses · Obs.: bem quente".

### Edge Cases
n- Opções e adicionais (preço, **custo**, limite, disponibilidade) são mantidos pelo ADM no
  cardápio (025), além do seed.

- Opção ou adicional que ficou indisponível depois de ir ao carrinho: o servidor remove a escolha
  e avisa "O adicional Chantilly acabou e saiu do seu Latte."; o preço é recalculado.
- Preço de um adicional mudou entre o carrinho e o pagamento: vale o preço do servidor no momento
  do pagamento, com aviso se o total mudar (mesma regra da 007 para o preço dos produtos).
- Observação só com espaços: é tratada como vazia.
- Cupom (022) com cafés participantes: o desconto vale sobre o preço do item **com** os
  adicionais.
- Cancelamento (017): o reembolso usa o valor pago do item, adicionais incluídos.
- Avaliação (019) e indicação do dia (006): são do café, não da personalização.
- "Pedir de novo" continua fora do escopo (010).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Os detalhes do café (006) MUST ter, abaixo dos tamanhos, as seções **Açúcar**,
  **Leite** (só nos cafés com leite), **Adicionais** e **Observação**, nessa ordem, seguindo o
  Design System (tokens e componentes por Factory, temas claro e escuro).
- **FR-002**: Açúcar MUST ter uma só escolha entre Sem açúcar, Pouco, Normal (padrão), Muito e
  Adoçante, sem custo.
- **FR-003**: Leite MUST ter uma só escolha entre Integral (padrão), Desnatado, Sem lactose, Aveia
  e Amêndoa; os vegetais têm custo adicional em R$ definido pelo servidor.
- **FR-004**: Adicionais MUST ter quantidade de 0 até o limite de cada um (padrões: dose extra de
  espresso até 2, chantilly até 1, calda de caramelo até 2, calda de chocolate até 2, canela até
  1), cada um com preço em R$ por unidade.
- **FR-005**: Quais opções e adicionais cada café aceita, seus preços e limites MUST vir do
  servidor (constitution, princípio V), e o seed (002) MUST trazer cafés com e sem leite e com
  conjuntos diferentes de adicionais.
- **FR-006**: O preço do item MUST ser calculado **pelo servidor**: (preço do tamanho + leite +
  soma dos adicionais) × quantidade. O app mostra a prévia, mas o valor do carrinho é sempre o do
  servidor.
- **FR-007**: O servidor MUST recusar personalizações inválidas: opção que o café não aceita,
  quantidade acima do limite, mais de uma escolha de açúcar ou de leite, observação acima de 100
  caracteres.
- **FR-008**: No carrinho (007), itens iguais em café, tamanho e personalização MUST somar
  quantidade; qualquer diferença MUST gerar uma linha separada. Cada linha MUST mostrar o resumo
  das escolhas e "Editar".
- **FR-009**: O detalhamento do pedido (016), o comprovante e a NFC-e simulada (018) MUST mostrar
  o resumo da personalização de cada item; na NFC-e, os adicionais pagos entram na descrição e no
  valor do item.
- **FR-010**: A observação MUST ser opcional, de até **100 caracteres**, com contador "N/100".
- **FR-011**: Loading e erros MUST seguir a 004 (catálogo ajustado com os casos desta spec).
- **FR-012** (segurança de texto — **verificar no `/speckit-plan`**, portão de segurança de texto
  da constitution 1.5.0): a **observação** é texto livre e MUST ser tratada como dado não
  confiável: validada no servidor (tamanho, caracteres de controle e quebras de linha
  removidos), gravada só por consulta parametrizada, exibida sempre como texto no app, e
  codificada ao entrar no PDF e no XML da 018 (sem virar marcação). Os identificadores de opção
  MUST ser conferidos contra a lista do servidor, nunca usados direto numa consulta. O plano MUST
  listar os testes com textos maliciosos que entram na esteira (009).

### Key Entities

- **Grupo de opção**: Açúcar ou Leite, com as opções, a padrão e o custo de cada uma.
- **Adicional**: nome, preço por unidade, limite, disponível ou não.
- **Opções do café**: quais grupos e adicionais cada café aceita (com preço e limite próprios,
  se houver).
- **Personalização do item**: açúcar, leite, adicionais com quantidade e observação, ligada a uma
  linha do carrinho ou do pedido, com os preços do momento do pagamento.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Em 100% dos testes, o preço mostrado nos detalhes é igual ao da linha do carrinho e
  ao do pedido pago, ao centavo.
- **SC-002**: O cliente personaliza açúcar, leite e um adicional e põe no carrinho em no máximo 5
  toques a partir dos detalhes.
- **SC-003**: 0 pedidos aceitos com opção que o café não aceita ou quantidade acima do limite,
  mesmo por chamada direta ao servidor.
- **SC-004**: 100% das personalizações pagas aparecem iguais no detalhamento, no comprovante e na
  NFC-e simulada.

## Assumptions

- Depende da 006 (detalhes do café), da 007 (carrinho e pagamento), da 016 e da 018 (resumo e
  documentos), da 001 e da 002 (contrato e seed) e da 004 (erros). Entra como **023**, sem
  renumerar, na **onda 4**, com a 007; o resumo no 016 e no 018 entra na onda 5 (ver
  `specs/ONDAS.md`).
- Preços de demonstração (ajustáveis no seed): leite vegetal + R$ 2,00; dose extra + R$ 3,00;
  chantilly + R$ 2,50; calda + R$ 2,00; canela + R$ 0,50.
- Lembrar a personalização preferida do cliente, informações de alergênicos e calorias ficam
  **fora do escopo**.
- O tamanho (P/M/G com ml) continua como na 006; esta spec só soma opções abaixo dele.
