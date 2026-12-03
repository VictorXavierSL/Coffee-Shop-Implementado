# Feature Specification: Comprovante do Pedido e Nota Fiscal (NFC-e) Simulada

**Feature Branch**: `018-comprovante-nota-fiscal` (sem branch git; diretório
`specs/018-comprovante-nota-fiscal`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 5 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Dentro da tela de detalhamento deve possuir um botão para baixar o
comprovante de pedido bem como a NF-e dele (usar um modelo, sem usar a API da SEFAZ, mas já deixar
o sistema pronto para receber)."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: Qual modelo de nota? → A: **NFC-e (modelo 65)**, a nota de consumidor que uma cafeteria
  emite de verdade, com DANFE NFC-e em formato de cupom, QR Code e chave de acesso. O pedido
  original falava em "NF-e"; a NF-e (modelo 55) fica fora do escopo.
- Q: Gerar PDF e salvar/compartilhar arquivos exige pacotes que o princípio X não permite. → A:
  **Exceção aprovada**: constitution **1.4.0** (princípios VII e X). O servidor gera os arquivos;
  o app usa um pacote gratuito para salvar ou compartilhar.
- Q: Quais arquivos o cliente baixa? → A: **Comprovante em PDF**; **nota em PDF (DANFE NFC-e) e
  em XML** (o arquivo oficial da nota, que deixa o sistema pronto para a SEFAZ).
- Q: E se o pedido for cancelado ou estornado depois da nota? → A: A nota é **marcada como
  cancelada** (como o evento de cancelamento real); os arquivos passam a ter a tarja
  **"CANCELADA"**. No reembolso parcial da 017, a nota continua cancelada e o comprovante mostra o
  valor devolvido.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Baixar o comprovante do pedido (Priority: P1)

Na tela de detalhamento do pedido (016), o cliente toca em **"Baixar comprovante"** e recebe um
PDF com os dados do pedido: número, data e hora, itens (nome, tamanho com ml, quantidade, preço),
subtotal, desconto, taxa de entrega, total em R$, forma de pagamento (bandeira e 4 últimos
dígitos, se cartão), endereço ou retirada e a situação do pedido. O arquivo pode ser salvo no
aparelho ou compartilhado.

**Why this priority**: é a prova da compra que o cliente mais usa; não depende da nota.

**Independent Test**: fazer um pedido aprovado, tocar em "Baixar comprovante", abrir o PDF e
conferir cada dado com a tela do pedido; depois compartilhar o arquivo por outro app.

**Acceptance Scenarios**:

1. **Given** um pedido com pagamento aprovado, **When** o cliente abre o detalhamento, **Then** vê
   o botão "Baixar comprovante".
2. **Given** o botão, **When** o cliente toca, **Then** o app mostra o loading compacto, recebe o
   PDF do servidor e oferece "Salvar" e "Compartilhar".
3. **Given** o PDF aberto, **When** o cliente confere, **Then** os itens, valores e total são os
   mesmos da tela do pedido, em R$, e o cartão aparece só com bandeira e 4 últimos dígitos.
4. **Given** um pedido cancelado com reembolso (017), **When** o cliente baixa o comprovante,
   **Then** o PDF mostra a tarja "CANCELADO", o valor devolvido, as taxas retidas e a situação do
   reembolso.
5. **Given** um pedido com pagamento recusado (sem compra), **When** o cliente abre o detalhamento,
   **Then** o botão de comprovante não aparece.

---

### User Story 2 - Baixar a nota fiscal (NFC-e) simulada (Priority: P1)

Quando o pagamento é aprovado, o servidor emite uma **NFC-e simulada**, montada a partir de um
modelo, sem falar com a SEFAZ. Na tela do pedido, o cliente toca em **"Nota fiscal"** e escolhe
**PDF** (o DANFE NFC-e, em formato de cupom, com QR Code e chave de acesso) ou **XML**. Todo
arquivo traz, bem visível, **"SEM VALOR FISCAL — DOCUMENTO DE DEMONSTRAÇÃO"**.

**Why this priority**: é o pedido do usuário e mostra o fluxo fiscal completo, ainda que
simulado.

**Independent Test**: fazer um pedido aprovado, baixar o PDF e o XML da nota e conferir: tarja de
demonstração, emitente fictício, chave de acesso com 44 dígitos, QR Code, itens e total iguais ao
pedido; abrir o XML e ver os mesmos dados.

**Acceptance Scenarios**:

1. **Given** um pedido com pagamento aprovado, **When** o cliente abre o detalhamento, **Then** vê
   o botão "Nota fiscal" com a situação "Emitida (demonstração)".
2. **Given** o botão, **When** o cliente toca, **Then** escolhe "PDF (DANFE)" ou "XML" e pode
   salvar ou compartilhar o arquivo.
3. **Given** o DANFE NFC-e, **When** o cliente o lê, **Then** vê emitente (dados fictícios da
   loja), itens com valores, total, forma de pagamento, número e série, data de emissão, chave de
   acesso, QR Code, protocolo simulado e a tarja "SEM VALOR FISCAL — DOCUMENTO DE DEMONSTRAÇÃO".
4. **Given** o XML, **When** é aberto, **Then** traz os mesmos dados do DANFE no formato do modelo
   65 e a marcação de ambiente de demonstração (homologação).
5. **Given** um pedido cancelado ou estornado depois da emissão, **When** o cliente baixa a nota,
   **Then** os arquivos mostram a tarja "CANCELADA" e a situação passa a "Cancelada
   (demonstração)".

---

### User Story 3 - Sistema pronto para a nota real (Priority: P2)

Quem mantém o servidor consegue trocar a emissão simulada por uma emissão real (SEFAZ ou um
serviço emissor) mudando só a configuração do servidor, sem mudar o app nem o contrato da API.
A documentação explica o que é simulado e o que faltaria para emitir de verdade.

**Why this priority**: o usuário pediu que o sistema fique pronto para receber a integração; não
muda o que o cliente vê agora.

**Independent Test**: ler `docs/SIMULACOES.md` (seção da nota) e conferir a lista de passos para a
emissão real; trocar a configuração para uma implementação de teste diferente e ver que o app
continua baixando os arquivos sem mudança.

**Acceptance Scenarios**:

1. **Given** o servidor, **When** a configuração aponta para a emissão simulada, **Then** as notas
   saem do modelo, sem nenhuma consulta externa.
2. **Given** outra implementação de emissor ligada pela configuração, **When** um pedido é
   aprovado, **Then** o app recebe a nota pelo mesmo contrato, sem nenhuma mudança.
3. **Given** a documentação, **When** alguém a lê, **Then** encontra: o que é simulado, os dados
   de emitente fictícios, o que a emissão real exige (certificado digital, credenciamento na
   SEFAZ-TO, CSC do QR Code, contingência) e como trocar.

### Edge Cases

- Emissão simulada falha (ex.: erro no modelo): o pedido **não** é afetado; a nota fica "Em
  processamento" e o servidor tenta de novo; o comprovante continua disponível.
- Cliente toca em "Nota fiscal" antes de a nota ficar pronta: vê "A nota está sendo emitida.
  Tente de novo em instantes."
- Sem internet ao baixar: vale a `no_internet` (004) só se a tela estiver carregando; num download
  pedido pelo botão, mensagem curta "Sem conexão. Tente baixar de novo." sem trocar de tela.
- Servidor não responde no download: mensagem curta "Não foi possível baixar agora." com "Tentar
  de novo", sem a tela de fora do ar (o pedido continua visível).
- Aparelho sem espaço ou sem permissão para salvar: o app oferece "Compartilhar" como
  alternativa.
- Pedido de outro cliente: o servidor recusa o download (`order_not_found`, 004).
- Pagamento por Pix ainda pendente (015): nem comprovante nem nota até a aprovação.
- Retirada: o comprovante e a nota mostram "Retirada na loja" no lugar do endereço.
- Repetir o download não emite outra nota: a nota de um pedido é única (mesmo número e chave).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A tela de detalhamento do pedido (016) MUST ter o botão **"Baixar comprovante"** em
  todo pedido com pagamento aprovado (em andamento, concluído, cancelado ou estornado).
- **FR-002**: O comprovante MUST ser um PDF com: nome da loja, número, data e hora do pedido,
  itens (nome, tamanho com ml, quantidade, preço unitário e total), subtotal, desconto, taxa de
  entrega, total, forma de pagamento (só bandeira e 4 últimos dígitos, se cartão), endereço de
  entrega ou "Retirada na loja", situação do pedido e, se cancelado, o valor devolvido, as taxas
  retidas e a situação do reembolso (017). Valores sempre em R$. (022) O desconto MUST mostrar o
  código do cupom. (023) Cada item MUST trazer o resumo da personalização, com os adicionais
  pagos na descrição e no valor do item (também na NFC-e simulada).
- **FR-003**: O comprovante MUST trazer a etiqueta "Demonstração" e a frase "Este comprovante não
  é documento fiscal."
- **FR-004**: Ao aprovar o pagamento, o servidor MUST emitir uma **NFC-e simulada (modelo 65)** do
  pedido, a partir de um modelo, **sem consultar a SEFAZ**, com: emitente fictício (razão social,
  CNPJ e inscrição estadual de demonstração, endereço da loja na Praça dos Girassóis), itens,
  valores, forma de pagamento, número, série, data de emissão, **chave de acesso de 44 dígitos**,
  QR Code (apontando para uma página de demonstração, não para a SEFAZ) e protocolo de
  autorização simulado.
- **FR-005**: Todo arquivo da nota MUST trazer, de forma visível, **"SEM VALOR FISCAL — DOCUMENTO
  DE DEMONSTRAÇÃO"**, e o XML MUST marcar o ambiente de demonstração (homologação). Os dados do
  emitente MUST ser claramente fictícios e MUST NOT copiar os de uma empresa real (constitution
  1.4.0, princípio VII).
- **FR-006**: A tela do pedido MUST ter o botão **"Nota fiscal"**, com a situação da nota (Em
  processamento, Emitida ou Cancelada, sempre com "(demonstração)"), que oferece **"PDF
  (DANFE)"** e **"XML"**.
- **FR-007**: O app MUST permitir **salvar** o arquivo no aparelho ou **compartilhar** por outros
  apps (exceção ao princípio X da emenda 1.4.0; o `/speckit-plan` MUST justificar o pacote
  escolhido e confirmar que é gratuito e de licença livre).
- **FR-008**: Os arquivos MUST ser gerados **pelo servidor** e entregues pelo contrato da API
  (constitution, princípio V); o app MUST NOT montar o comprovante nem a nota.
- **FR-009**: A emissão MUST ficar atrás de uma interface no servidor (emissor de documento fiscal),
  com a implementação simulada e espaço para a real, trocáveis por configuração, sem mudar o app
  nem o contrato.
- **FR-010**: Um pedido MUST ter **uma única nota**: baixar de novo devolve a mesma nota (mesmo
  número e chave); a emissão MUST ser idempotente.
- **FR-011**: Quando o pedido for cancelado ou estornado depois da emissão (016 FR-026/027, 017,
  ou estorno da 007), o servidor MUST registrar o **cancelamento da nota** (evento simulado), e os
  arquivos MUST passar a mostrar a tarja **"CANCELADA"**.
- **FR-012**: Se a emissão simulada falhar, o pedido MUST seguir normalmente; a nota fica "Em
  processamento" e o servidor tenta de novo.
- **FR-013**: Só o dono do pedido MUST poder baixar o comprovante e a nota.
- **FR-014**: O que é simulado, os dados fictícios, o modelo usado, o que a emissão real exige
  (certificado digital, credenciamento na SEFAZ-TO, código de segurança do contribuinte para o QR
  Code, contingência) e **como trocar** MUST estar em `docs/SIMULACOES.md` (seção da nota) e
  citados no README.
- **FR-015**: Downloads MUST seguir a 004: loading compacto no botão; falhas com mensagem curta e
  "Tentar de novo", sem tela de erro em tela inteira.
- **FR-016** (segurança de texto — **verificar no `/speckit-plan`**, pedido do usuário em
  2026-12-02): Os textos do cliente que entram nos arquivos (nome, endereço, complemento,
  referência, comentários) MUST ser escapados ao gerar o PDF e o XML: o XML MUST NOT aceitar
  entidades externas nem marcação vinda do texto (contra injeção de XML), o PDF MUST NOT ter
  conteúdo ativo, e o nome do arquivo MUST ser gerado pelo servidor, nunca pelo texto do cliente.
  Esses textos MUST ser tratados como **dados não confiáveis**: validados no servidor (tamanho
  máximo, formato e caracteres permitidos; a validação do app só ajuda o cliente e nunca
  substitui a do servidor) e MUST NOT ser interpretados como comando em nenhuma camada. O plano
  MUST mostrar como a feature se protege de **injeção de SQL** (consultas ao banco sempre
  parametrizadas, nunca montadas juntando texto), e quais testes com textos maliciosos (ex.:
  `' OR '1'='1`, `<script>alert(1)</script>`, quebras de linha, caracteres de controle e textos
  gigantes) entram na esteira (009).

### Key Entities

- **Comprovante**: pedido, data de geração, dados do pedido no momento da compra e situação
  (normal ou cancelado, com reembolso).
- **Nota fiscal (NFC-e simulada)**: pedido, número, série, chave de acesso, data de emissão,
  protocolo simulado, ambiente (demonstração), situação (em processamento, emitida, cancelada),
  arquivo XML e arquivo PDF (DANFE NFC-e).
- **Emitente de demonstração**: razão social, CNPJ, inscrição estadual e endereço fictícios da
  loja.
- **Evento de cancelamento da nota**: nota, data e motivo (cancelamento do pedido ou estorno).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: O cliente baixa o comprovante ou a nota em no máximo **2 toques** a partir do
  detalhamento do pedido.
- **SC-002**: Em 100% dos pedidos aprovados, o comprovante e a nota têm itens, quantidades e total
  iguais aos do pedido, ao centavo.
- **SC-003**: 100% dos arquivos de nota trazem a tarja "SEM VALOR FISCAL — DOCUMENTO DE
  DEMONSTRAÇÃO" e emitente fictício (0 arquivos sem a tarja em teste).
- **SC-004**: Trocar o emissor simulado por outra implementação exige **0** mudanças no app e no
  contrato.
- **SC-005**: Baixar a nota de um mesmo pedido várias vezes devolve sempre **a mesma** chave de
  acesso (0 notas duplicadas).
- **SC-006**: 100% dos pedidos cancelados ou estornados depois da emissão têm a nota com a tarja
  "CANCELADA".

## Assumptions

- Depende das features 001 (rotas de comprovante e nota no contrato), 002 (servidor), 004 (erros),
  007 (pagamento e estorno), 016 (tela de detalhamento) e 017 (cancelamento e reembolso). Entra
  como **018**, sem renumerar, na **onda 5**, com a 016 (ver `specs/ONDAS.md`).
- A nota é emitida na aprovação do pagamento, como numa venda real de balcão.
- O cliente não é identificado na nota (consumidor final sem CPF), o que a NFC-e permite; "CPF na
  nota" fica fora do escopo nesta versão.
- O comprovante e a nota simulada não têm valor fiscal; o uso real exige a integração descrita na
  FR-014.
- NF-e modelo 55, nota para CNPJ, impostos detalhados por regime tributário e envio da nota por
  e-mail ficam **fora do escopo** (impostos aparecem como valores aproximados de demonstração).
- As prévias visuais (01–04) não mostram esta feature e não foram alteradas.
