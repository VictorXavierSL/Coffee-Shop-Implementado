# Feature Specification: Notificações no App (Sino na Home)

**Feature Branch**: `020-notificacoes` (sem branch git; diretório `specs/020-notificacoes`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 5 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Notificações. Uma lista de avisos: pedido saiu, chegou, pagamento
estornado, Pix expirando. Sendo um botão presente no menu inicial com um sino que comportará as
notificações."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: As notificações aparecem também na barra do celular, com o app fechado? → A: **Não. Só
  dentro do app**: sino na Home com a lista e, com o app aberto em outra tela, um aviso curto no
  topo. Sem pacote novo (princípio X mantido); notificações do sistema continuam fora do escopo
  (como na 016).
- Q: Quais avisos entram, além dos quatro pedidos (pedido saiu, chegou, pagamento estornado, Pix
  expirando)? → A: Também **pedido confirmado e entregue** (e "pronto para retirada"),
  **cancelamento e reembolso** (016 e 017) e **nota fiscal emitida e convite para avaliar** (018 e
  019).

### Session 2026-12-03 (plan da onda 5)

- Q: Sino na barra superior (spec) ou aba "Notificações" da barra inferior (README)? → A: **aba da
  barra inferior** (o README prevalece). Em toda a spec, onde se lê "sino" vale **a aba
  "Notificações" com o contador**; não há sino na barra superior.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Ver as notificações pelo sino da Home (Priority: P1)

Na barra superior da Home, um **sino** mostra quantas notificações não foram lidas. Ao tocar, o
cliente vê a lista de avisos, da mais nova para a mais antiga, cada uma com ícone, título, texto
curto e há quanto tempo chegou. Tocar num aviso o marca como lido e leva à tela certa (o pedido,
o Pix, a avaliação).

**Why this priority**: é o pedido do usuário; reúne num lugar só tudo o que aconteceu com os
pedidos.

**Independent Test**: fazer um pedido, avançar o status até "Saiu para entrega" pela operação de
demonstração, voltar à Home e ver o sino com "2"; abrir a lista, tocar em "Seu pedido saiu para
entrega" e chegar ao detalhamento do pedido (016); voltar e ver o contador em "1".

**Acceptance Scenarios**:

1. **Given** notificações não lidas, **When** o cliente está na Home, **Then** o sino mostra o
   número de não lidas (até "9+"); sem não lidas, o sino aparece sem número.
2. **Given** o sino, **When** o cliente toca, **Then** abre a lista de notificações, da mais nova
   para a mais antiga, com as não lidas destacadas.
3. **Given** um aviso de pedido, **When** o cliente toca, **Then** ele fica lido e o app abre o
   detalhamento daquele pedido (016).
4. **Given** a lista, **When** o cliente toca em "Marcar todas como lidas", **Then** todas ficam
   lidas e o contador do sino zera.
5. **Given** um cliente sem notificações, **When** abre a lista, **Then** vê o estado vazio
   "Nenhuma notificação por aqui." com o café fumegante parado.

---

### User Story 2 - Receber o aviso com o app aberto em outra tela (Priority: P1)

Se algo acontece enquanto o cliente usa o app (ex.: está no cardápio e o pedido sai para
entrega), aparece no topo da tela um **aviso curto** com o título, que some sozinho em alguns
segundos ou pode ser tocado para ir à tela certa. O sino da Home é atualizado.

**Why this priority**: sem isso, o cliente só descobre o que aconteceu ao voltar à Home.

**Independent Test**: com o app aberto nos detalhes de um café, avançar o status do pedido e ver o
aviso no topo em até 10 segundos; tocar nele e chegar ao detalhamento do pedido.

**Acceptance Scenarios**:

1. **Given** o app aberto fora da Home, **When** chega uma notificação, **Then** em até 10
   segundos aparece o aviso curto no topo, que some sozinho depois de 4 segundos.
2. **Given** o aviso, **When** o cliente toca nele, **Then** vai à tela certa e a notificação fica
   lida.
3. **Given** o cliente já está na tela daquele assunto (ex.: no detalhamento do mesmo pedido, ou
   na tela do Pix), **When** a notificação chega, **Then** o aviso curto **não** aparece (a tela
   já mostra a novidade), mas a notificação entra na lista.
4. **Given** uma animação em tela inteira tocando (resultado do pagamento, motinha na porta,
   pedido cancelado, telas de erro), **When** chega uma notificação, **Then** o aviso espera a
   animação terminar.

---

### User Story 3 - Avisos de pagamento e de Pix (Priority: P2)

O cliente é avisado quando um pagamento é estornado, quando um reembolso fica disponível ou é
concluído, quando a nota fiscal é emitida e quando o Pix está perto de expirar.

**Why this priority**: são os avisos que envolvem dinheiro; vêm depois dos de pedido, que são os
mais frequentes.

**Independent Test**: gerar um Pix e sair da tela do Pix; 2 minutos antes de expirar, ver o aviso
"Seu Pix expira em 2 minutos" e, ao tocar, voltar à tela do Pix (015).

**Acceptance Scenarios**:

1. **Given** um Pix pendente, **When** faltam 2 minutos para expirar e o cliente não está na tela
   do Pix, **Then** recebe "Seu Pix expira em 2 minutos", que leva à tela do Pix (015).
2. **Given** um pagamento estornado (007), **When** isso acontece, **Then** recebe "O valor de
   R$ X foi estornado", que leva ao pedido.
3. **Given** um reembolso disponível ou concluído (017), **When** isso acontece, **Then** recebe o
   aviso correspondente, que leva ao pedido.
4. **Given** um Pix que já foi pago ou expirou, **When** chegaria a hora do aviso de expiração,
   **Then** o aviso não é criado.

### Edge Cases
n- Decisão do ADM na revisão (025): o cliente recebe a notificação do resultado final (pedido
  entregue, cancelado ou estornado), nunca da marcação escondida do entregador.

- Várias mudanças de status juntas (ex.: o app ficou fechado): cada uma vira uma notificação, na
  ordem em que aconteceram; o aviso curto mostra só a mais recente, com "+N".
- Aviso de um pedido que depois foi cancelado: o aviso antigo continua na lista e leva ao pedido,
  que mostra o estado atual.
- Divergência na entrega (016, FR-025): o cliente **não** recebe aviso da marcação do entregador
  (ela é invisível para ele).
- Sessão expirada ou "Sair": a lista não aparece; ao entrar de novo, as notificações da conta
  voltam.
- Sem internet: o sino mostra o último número conhecido; a lista vale a `no_internet` (004).
- Servidor sem resposta ao atualizar o contador: o sino mantém o último número, sem tela de erro.
- Sons desligados ou aparelho no silencioso (012): o aviso curto aparece sem som.
- Notificações antigas: ficam na lista por 30 dias e depois somem.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001** (ajustado em 2026-12-03, decisão do dono, README prevalece): a aba **"Notificações"**
  da barra inferior da Home MUST mostrar o número de notificações não lidas (até "9+") e abrir a
  **lista de notificações**. ~~Sino na barra superior~~ substituído pela aba.
- **FR-002**: A lista MUST mostrar as notificações da mais nova para a mais antiga, cada uma com
  ícone do tipo, título, texto curto e tempo relativo ("há 5 min"), com as não lidas destacadas,
  carregando 20 por vez, e o botão "Marcar todas como lidas".
- **FR-003**: Tocar numa notificação MUST marcá-la como lida e abrir a tela ligada a ela, conforme
  a tabela da FR-004.
- **FR-004**: O servidor MUST criar estas notificações:

  | Evento | Título | Leva a |
  |---|---|---|
  | Pagamento aprovado / pedido confirmado | "Pedido confirmado" | Detalhamento do pedido (016) |
  | Pedido pronto para retirada | "Seu pedido está pronto para retirada" | Detalhamento do pedido |
  | Pedido saiu para entrega | "Seu pedido saiu para entrega" | Detalhamento do pedido |
  | Pedido chegou à porta | "Seu café está na porta!" | Detalhamento do pedido |
  | Pedido entregue / retirado | "Pedido entregue. Bom café!" | Detalhamento do pedido |
  | Pagamento estornado (007) | "O valor de R$ X foi estornado" | Detalhamento do pedido |
  | Pedido cancelado por você (017) | "Pedido cancelado" | Detalhamento do pedido |
  | Entregador não encontrou o cliente (028: cliente ausente, nova tentativa) | "O entregador não encontrou você. Ele vai tentar de novo em breve." | Detalhamento do pedido |
  | Pedido cancelado na entrega (016: ausente por decisão do ADM, ou recusado) | O motivo da 016 (FR-026/027) | Detalhamento do pedido |
  | Reembolso disponível / concluído (017) | "Reembolso disponível: R$ X" / "Reembolso concluído: R$ X" | Detalhamento do pedido |
  | Pix perto de expirar (015) | "Seu Pix expira em 2 minutos" | Tela do Pix |
  | Nota fiscal emitida (018) | "Nota fiscal disponível (demonstração)" | Detalhamento do pedido |
  | Convite para avaliar (019) | "Conte como foi seu pedido" | Tela de avaliação (019) |
  | Nova mensagem no chat (029), só como aviso curto fora da tela do chat | "Nova mensagem do entregador" | Chat do pedido (029) |

- **FR-005**: As notificações MUST ser criadas e guardadas **pelo servidor**, por conta, e
  entregues pelo contrato da API (constitution, princípio V); o app MUST NOT criá-las sozinho.
- **FR-006**: Com o app aberto, o app MUST buscar notificações novas sozinho e mostrá-las em até
  **10 segundos** depois do evento.
- **FR-007**: Fora da Home, uma notificação nova MUST aparecer como **aviso curto no topo** por 4
  segundos (tocável), exceto quando o cliente já está na tela daquele assunto ou quando uma
  animação em tela inteira está tocando (o aviso espera o fim dela).
- **FR-008**: O aviso curto MUST ter um som macio de aviso, da família do local (012), respeitando
  "Sons do app" e o silencioso.
- **FR-009**: O aviso de Pix MUST ser criado 2 minutos antes de o Pix expirar, só se ele continuar
  pendente.
- **FR-010**: Um cliente MUST ver só as próprias notificações; marcações do entregador que a 016
  esconde do cliente MUST NOT gerar notificação.
- **FR-011**: Notificações com mais de **30 dias** MUST deixar de aparecer.
- **FR-012**: As notificações MUST ficar **só dentro do app**; notificações do sistema (barra do
  celular com o app fechado) estão fora do escopo.
- **FR-013**: Loading e erros MUST seguir a 004; o contador do sino nunca abre tela de erro.
- **FR-014**: Os textos das notificações MUST vir do servidor como texto puro, sem marcação, e o
  app MUST exibi-los sempre como texto (segurança de texto, como nas demais features — verificar
  no `/speckit-plan`).

### Key Entities

- **Notificação**: cliente, tipo (tabela da FR-004), título, texto, destino (tela e
  identificador do pedido ou do Pix), data, lida ou não lida.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Em 100% dos eventos da FR-004, a notificação aparece no app em até 10 segundos com
  o app aberto.
- **SC-002**: Do sino até a tela do assunto, o cliente chega em no máximo **2 toques**.
- **SC-003**: O contador do sino é igual ao número de não lidas da lista em 100% dos testes.
- **SC-004**: 0 notificações de outro cliente e 0 notificações de marcações escondidas do
  entregador aparecem em teste.
- **SC-005**: 0 avisos curtos aparecem por cima de animações em tela inteira ou na tela do mesmo
  assunto.

## Assumptions

- Depende das features 001 (rotas de notificações no contrato), 002 (servidor), 004 (erros), 006
  (barra superior da Home), 007, 015, 016, 017, 018 e 019 (eventos), e 012 (som do aviso). Entra
  como **020**, sem renumerar, na **onda 5**, depois da 016 a 019 (ver `specs/ONDAS.md`).
- A barra superior da Home no Figma recebe o sino ao lado dos elementos existentes; a posição
  exata fica para o plano.
- O som do aviso é um novo som macio da 012 (`notification_in`), com créditos como os demais.
- Preferências por tipo de notificação ("não quero ser avisado de X") e notificações de
  promoções ficam **fora do escopo**.
- As prévias visuais (01–04) não mostram o sino e não foram alteradas.
