# Feature Specification: Termos de Uso, Privacidade (LGPD) e Créditos do Projeto

**Feature Branch**: `021-termos-privacidade` (sem branch git; diretório `specs/021-termos-privacidade`)

**Created**: 2026-12-02

**Status**: Draft

**Onda**: 2 (parte A) e 6 (parte B) — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04 não mostra estas telas: usar os tokens e componentes do DS no mesmo estilo — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Termos de uso e privacidade. Seria um aceite no cadastro, ligado ao
princípio VIII (segurança de mercado), usando os princípios da LGPD e os principais métodos de
segurança para guardar os dados do cartão. Ao se cadastrar o usuário deve concordar com os termos
de Uso e serviço. Também aqui deve ter os créditos de uso dizendo que o sistema não possui um fim
financeiro e apenas serve como ferramenta de estudo."

## Clarifications

### Session 2026-12-02 (antes da escrita da spec)

- Q: A LGPD garante ver, corrigir, exportar e apagar os próprios dados; a 010 deixava "excluir a
  conta" e "exportar os dados" fora do escopo. O que entra? → A: **Os dois entram nesta spec**:
  "Baixar meus dados" e "Excluir minha conta" no perfil. A 010 foi ajustada (saem do "fora do
  escopo").
- Q: Como ficam os dados do cartão? → A: **Continuam só mascarados** (bandeira, 4 últimos
  dígitos, nome e validade; número completo e código de segurança nunca guardados), como já dizem
  a 007 (FR-012) e a 011. Esta spec documenta essas medidas nos termos e deixa descrito o que um
  processador de pagamento real exigiria (tokenização, criptografia, canal seguro). Nada muda na
  007 nem na 011.
- Q: Onde ficam os termos, a privacidade e os créditos? → A: **Aceite obrigatório no cadastro**
  (com links), seção **"Termos, privacidade e créditos" no perfil** e um **rodapé curto no
  login** ("Projeto de estudo, sem fim comercial").
- Q: Ao mudar a versão dos termos, quem já tem conta aceita de novo? → A: **Sim, no próximo
  login**, antes da Home, inclusive contas de demonstração e as de Google/Apple. Recusar
  desconecta.

### Session 2026-12-02 (plano da 021-A)

- Q: Como aparecem os autores nos Créditos (FR-008)? → A: os Créditos agradecem **ao professor
  Malfate** (disciplina Mobile II), **aos autores do arquivo Figma original** *Coffee Shop Mobile
  App Design* (Figma Community) e **ao dono do repositório no GitHub** (`VictorXavierSL`).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Aceitar os termos ao criar a conta (Priority: P1)

No cadastro (005), antes de "Criar conta", o cliente vê a caixa "Li e concordo com os **Termos
de Uso** e a **Política de Privacidade**", com os dois nomes tocáveis. Sem marcar a caixa, o botão
fica desativado. O aceite é guardado com a versão dos termos e a data.

**Why this priority**: é o pedido central do usuário; nenhuma conta nasce sem o aceite.

**Independent Test**: abrir o cadastro, preencher tudo e ver "Criar conta" desativado; abrir os
Termos pelo link, voltar com os dados mantidos, marcar a caixa e criar a conta; conferir no
servidor o aceite com versão e data.

**Acceptance Scenarios**:

1. **Given** o cadastro preenchido sem a caixa marcada, **When** o cliente olha o botão,
   **Then** "Criar conta" está desativado, com a dica "Aceite os termos para continuar.".
2. **Given** o cadastro, **When** o cliente toca em "Termos de Uso" ou "Política de
   Privacidade", **Then** o texto abre numa tela de leitura e, ao voltar, os dados digitados
   continuam lá.
3. **Given** a caixa marcada, **When** a conta é criada, **Then** o servidor guarda o aceite
   (conta, versão dos Termos, versão da Política, data e hora).
4. **Given** uma tentativa de criar conta sem aceite (ex.: chamada direta ao servidor), **When**
   ela chega, **Then** o servidor recusa com erro de validação.
5. **Given** o primeiro acesso por "Continuar com Google" ou "Continuar com Apple", **When** a
   autorização simulada termina, **Then** aparece a tela de aceite antes do endereço obrigatório
   (014) e da Home.

---

### User Story 2 - Ler os termos, a privacidade e os créditos a qualquer hora (Priority: P1)

No perfil (010), a seção **"Termos, privacidade e créditos"** abre três textos: Termos de Uso,
Política de Privacidade e Créditos. No login, um rodapé curto lembra que é um projeto de estudo e
leva aos Créditos.

**Why this priority**: o usuário pediu os créditos e o aviso de que o sistema não tem fim
financeiro; a LGPD pede que a política fique sempre acessível.

**Independent Test**: no login, tocar no rodapé e ler os Créditos; entrar, abrir o perfil e ler os
três textos, cada um com versão e data de vigência.

**Acceptance Scenarios**:

1. **Given** a tela de login ou de boas-vindas, **When** o cliente olha o rodapé, **Then** vê
   "Projeto de estudo, sem fim comercial · Créditos", que abre os Créditos sem precisar entrar.
2. **Given** o perfil, **When** o cliente abre "Termos, privacidade e créditos", **Then** vê os
   três textos, cada um com versão e "Vigente desde DD/MM/AAAA".
3. **Given** os Créditos, **When** o cliente lê, **Then** vê que o app **não tem fim financeiro
   nem comercial** e serve **apenas como ferramenta de estudo** (disciplina Mobile II), que
   pagamentos, Pix, cartões e nota fiscal são **simulados** e que nenhum valor é cobrado, além
   dos créditos de terceiros (FR-008).

---

### User Story 3 - Aceitar uma nova versão dos termos (Priority: P2)

Quando os Termos ou a Política mudam de versão, no próximo login o cliente vê o que mudou e
precisa aceitar para seguir. Recusar desconecta a conta.

**Why this priority**: mantém o aceite válido para todos, inclusive para contas já existentes e
de demonstração.

**Independent Test**: com uma conta já aceita, publicar uma versão nova no servidor de
demonstração; entrar e ver a tela de aceite antes da Home; recusar e voltar ao login; entrar de
novo, aceitar e chegar à Home.

**Acceptance Scenarios**:

1. **Given** uma versão nova, **When** o cliente entra (login, senha, boas-vindas ou
   Google/Apple), **Then** vê a tela "Atualizamos nossos termos" com o resumo das mudanças, os
   links e os botões "Aceitar e continuar" e "Agora não".
2. **Given** essa tela, **When** o cliente toca em "Agora não", **Then** a sessão é encerrada e
   ele volta ao login, sem perder a conta.
3. **Given** um cliente com sessão aberta quando a versão muda, **When** o app faz a próxima
   chamada ao servidor, **Then** o servidor responde que falta o aceite e o app abre a mesma tela.
4. **Given** as contas de demonstração do seed, **When** o banco é restaurado, **Then** elas já
   vêm com o aceite da versão atual.

---

### User Story 4 - Baixar meus dados (Priority: P2)

No perfil, "Baixar meus dados" gera um arquivo com tudo o que o sistema guarda sobre o cliente,
que ele salva ou compartilha.

**Why this priority**: direito de acesso e portabilidade da LGPD (art. 18).

**Independent Test**: com o usuário de demonstração, tocar em "Baixar meus dados", salvar o
arquivo e conferir perfil, endereços, cartões mascarados, pedidos, avaliações, favoritos,
notificações e aceites; conferir que não há senha, número completo de cartão nem código de
segurança.

**Acceptance Scenarios**:

1. **Given** o perfil, **When** o cliente toca em "Baixar meus dados" e confirma a senha (ou
   repete a autorização do Google/Apple), **Then** recebe um arquivo legível por pessoas e por
   máquinas com os dados da conta, que pode salvar ou compartilhar (como na 018).
2. **Given** o arquivo, **When** é aberto, **Then** contém perfil, endereços, cartões só
   mascarados, pedidos, pagamentos (sem dados de cartão), avaliações, favoritos, notificações e
   o histórico de aceites, e **não** contém senha, hash de senha, tokens, número completo de
   cartão nem código de segurança.
3. **Given** mais de um pedido de arquivo em 1 hora, **When** o cliente tenta de novo, **Then**
   recebe "Você já baixou seus dados há pouco. Tente de novo em alguns minutos.".

---

### User Story 5 - Excluir minha conta (Priority: P2)

No perfil, "Excluir minha conta" apaga a conta e os dados pessoais, depois de uma confirmação
forte. O que a lei manda guardar (pedidos e notas) fica sem o nome do cliente.

**Why this priority**: direito de eliminação da LGPD (art. 18).

**Independent Test**: criar uma conta, fazer um pedido até "entregue", excluir a conta e
conferir que não dá mais para entrar, que o perfil, endereços, cartões, favoritos e notificações
sumiram e que o pedido e a nota ficaram com "Cliente removido".

**Acceptance Scenarios**:

1. **Given** o perfil, **When** o cliente toca em "Excluir minha conta", **Then** vê o que será
   apagado, o que será guardado sem o nome dele (pedidos e notas, por obrigação fiscal simulada)
   e que a ação **não pode ser desfeita**, e precisa digitar a senha (ou, em conta Google/Apple,
   digitar "EXCLUIR") para confirmar.
2. **Given** a confirmação, **When** a conta é excluída, **Then** a sessão é encerrada em todos
   os aparelhos, a conta lembrada é esquecida (005) e o app mostra "Sua conta foi excluída." e
   volta ao login completo.
3. **Given** um pedido em andamento (ainda não entregue, retirado ou cancelado), **When** o
   cliente tenta excluir, **Then** recebe "Você tem um pedido em andamento. Espere a entrega ou
   cancele o pedido antes de excluir a conta." e nada é apagado.
4. **Given** um reembolso disponível ainda não solicitado (017), **When** o cliente tenta
   excluir, **Then** é avisado de que perderá o reembolso e precisa confirmar de novo.
5. **Given** uma conta excluída, **When** alguém tenta entrar com o mesmo e-mail ou nome de
   usuário, **Then** recebe a mensagem genérica de credenciais inválidas (005); e-mail e nome de
   usuário ficam livres para uma conta nova.

### Edge Cases

- Acesso do ADM (024–026): o ADM vê só os dados necessários ao suporte, nunca senha, tokens ou
  cartão, e toda ação dele fica no registro de auditoria; a Política (FR-005) MUST dizer isso. O
  ADM não exclui a conta de um cliente (é direito do titular). Uma conta ADM pode excluir a
  própria conta, desde que não seja o último ADM ativo.
- Entregador (028): a Política (FR-005) MUST dizer que a **localização** do entregador é usada só
  durante as entregas, mostrada ao cliente do pedido e guardada por até 24 horas; e que o
  entregador vê nome e endereço do cliente só enquanto a entrega está em andamento.
- Chat (029): a Política (FR-005) MUST dizer que as conversas da entrega ficam guardadas por **6
  meses** depois do pedido, podem ser lidas pelo ADM para resolver problemas de entrega e, na
  exclusão da conta (FR-011), são **anonimizadas** e mantidas até completar os 6 meses.

- Avaliações de uma conta excluída (019): continuam na média do café, mas aparecem como "Cliente"
  sem nome, sem foto e sem o selo de compra ligado à pessoa.
- Conta de demonstração excluída: volta ao restaurar o banco de demonstração (002).
- Termos não carregam (sem internet ou servidor fora do ar): o cadastro não pode ser concluído e
  vale a inter tela da 004; o rodapé do login continua visível.
- Versão nova publicada durante o cadastro: o servidor recusa o aceite da versão velha e o app
  mostra a versão nova para o cliente marcar de novo.
- Exportação muito grande: o arquivo é gerado pelo servidor; se demorar, vale o loading da 004.
- Falha ao salvar o arquivo exportado: mesma regra da 018 (oferecer "Compartilhar").
- Excluir a conta sem internet: a ação não começa; nada é apagado pela metade (a exclusão é tudo
  ou nada no servidor).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O cadastro (005) MUST ter a caixa de aceite "Li e concordo com os Termos de Uso e a
  Política de Privacidade", desmarcada por padrão, com links para os dois textos; sem ela,
  "Criar conta" fica desativado e o servidor recusa a criação.
- **FR-002**: O servidor MUST guardar cada aceite: conta, versão dos Termos, versão da Política,
  data e hora e origem (cadastro, Google, Apple ou nova versão). Aceites antigos MUST NOT ser
  apagados enquanto a conta existir.
- **FR-003**: Os textos MUST vir do servidor (constitution, princípio V), cada um com versão e
  data de vigência, em linguagem simples, e MUST ser lidos sem login (para o cadastro e o rodapé).
- **FR-004**: Os **Termos de Uso** MUST dizer, no mínimo: que é um projeto de estudo sem fim
  comercial; que pagamentos, Pix, cartões, e-mails e nota fiscal são simulados e nada é cobrado;
  as regras de uso da conta; as políticas de cancelamento e reembolso (017) e de avaliações
  (019), por link; e que a loja (Praça dos Girassóis, Palmas-TO) é fictícia.
- **FR-005**: A **Política de Privacidade** MUST seguir os princípios da LGPD (Lei 13.709/2018,
  art. 6º) e dizer, no mínimo:
  - quais dados são coletados (conta, foto, endereços, cartões mascarados, pedidos, avaliações,
    favoritos, notificações, aceites) e para que cada um serve (finalidade);
  - a base legal de cada uso (execução do contrato, consentimento, obrigação legal simulada);
  - que só se coleta o necessário (necessidade) e por quanto tempo se guarda (notificações 30
    dias, pedidos e notas enquanto a lei pedir, o resto até a exclusão da conta);
  - com quem os dados são compartilhados (ninguém para fins comerciais; os serviços gratuitos de
    mapa e de CEP recebem só endereço ou CEP, sempre pelo servidor);
  - os direitos do titular e como exercê-los no app (ver e corrigir no perfil, baixar os dados,
    excluir a conta, revogar o consentimento excluindo a conta);
  - as medidas de segurança (FR-006) e um contato fictício do controlador para dúvidas.
  - (005 e 031) o que fica **no aparelho**: o lembrete da conta lembrada (cookie protegido na web,
    cofre do sistema no celular), apagado ao sair ou trocar de conta, e as **últimas 5 buscas**,
    que não vão ao servidor e podem ser limpas na tela de busca.
- **FR-006**: A Política MUST descrever as medidas de segurança do sistema, ligadas ao princípio
  VIII da constitution: senhas só com hash forte e salt; sessões que expiram; limite de
  tentativas; validação no servidor e consultas parametrizadas; e, para o cartão, as práticas de
  mercado (PCI DSS) já exigidas pela 007 (FR-012) e pela 011: **o número completo e o código de
  segurança nunca são guardados nem devolvidos**, só bandeira, 4 últimos dígitos, nome e
  validade. `docs/SIMULACOES.md` MUST explicar o que um processador real exigiria (tokenização
  pelo processador, criptografia em trânsito e em repouso, ambiente certificado).
- **FR-007**: Login e boas-vindas (005) MUST ter o rodapé "Projeto de estudo, sem fim comercial ·
  Créditos", e o perfil (010) MUST ter a seção "Termos, privacidade e créditos" com os três
  textos e as ações "Baixar meus dados" e "Excluir minha conta".
- **FR-008**: Os **Créditos** MUST dizer que o sistema **não tem fim financeiro** e serve
  **apenas como ferramenta de estudo**, e MUST listar: a disciplina e os autores do projeto; o
  padrão visual (prévia 04, constitution 2.0.0) e o ponto de partida dele (Figma *Coffee Shop Mobile App Design*); os sons e as bases gratuitas (`docs/CREDITOS.md`, 012); a
  atribuição do serviço de mapa (008) e do serviço de CEP (014); e os pacotes de terceiros
  usados, com suas licenças.
- **FR-009**: Quando a versão dos Termos ou da Política mudar, o servidor MUST exigir o novo
  aceite: o login (por qualquer meio) leva à tela "Atualizamos nossos termos" antes da Home, e
  chamadas com sessão aberta respondem que falta o aceite. "Agora não" MUST encerrar a sessão.
- **FR-010**: "Baixar meus dados" MUST pedir a senha (ou a autorização simulada do provedor) e
  gerar, no servidor, um arquivo legível com os dados da FR-005, **sem** senha, hash, tokens,
  número completo de cartão nem código de segurança; no máximo 1 pedido por hora por conta.
- **FR-011**: "Excluir minha conta" MUST pedir confirmação forte (senha, ou digitar "EXCLUIR" em
  conta Google/Apple), ser recusada com pedido em andamento, avisar sobre reembolso não
  solicitado e, ao concluir, **apagar** perfil, foto, endereços, cartões, favoritos, notificações
  e sessões, **anonimizar** pedidos, notas e avaliações ("Cliente removido" / "Cliente") e
  guardar só o registro mínimo da exclusão (data, sem dados pessoais). A exclusão MUST ser tudo
  ou nada.
- **FR-012**: As contas de demonstração (005) MUST vir do seed com o aceite da versão atual, e
  restaurar o banco (002) MUST recriar as contas de demonstração excluídas.
- **FR-013**: Loading e erros MUST seguir a 004 (catálogo ajustado com os casos desta spec).
- **FR-014** (segurança de texto — **verificar no `/speckit-plan`**, princípio VIII e portão de
  segurança de texto da constitution 1.5.0): a senha e a palavra "EXCLUIR" digitadas na
  confirmação MUST ser validadas no servidor, e os textos dos Termos, da Política e dos Créditos
  MUST ser exibidos sempre como texto (sem interpretar marcação vinda do servidor como código). O
  arquivo exportado MUST codificar os textos do cliente (nomes, comentários, endereços) para que
  não virem fórmula ou código ao serem abertos em outros programas. O plano MUST listar esses
  campos e os testes com textos maliciosos que entram na esteira (009).

### Key Entities

- **Documento legal**: tipo (Termos, Política, Créditos), versão, data de vigência, texto e
  resumo das mudanças.
- **Aceite**: conta, versão dos Termos, versão da Política, data e hora, origem.
- **Pedido de exportação**: conta, data, situação (gerando, pronto, falhou).
- **Registro de exclusão**: data e hora da exclusão, sem dados pessoais.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% das contas criadas (por qualquer meio) têm um aceite guardado; 0 contas criadas
  sem aceite em teste, inclusive por chamada direta ao servidor.
- **SC-002**: Com uma versão nova, 100% dos logins passam pela tela de aceite antes da Home.
- **SC-003**: Os Créditos, com o aviso "sem fim financeiro, só ferramenta de estudo", podem ser
  abertos em no máximo 2 toques a partir do login e do perfil.
- **SC-004**: 0 ocorrências de senha, hash, token, número completo de cartão ou código de
  segurança no arquivo exportado.
- **SC-005**: Depois de excluir a conta, 0 dados pessoais da conta são encontrados no banco
  (fora o registro mínimo de exclusão), e pedidos e notas continuam consultáveis, sem nome.
- **SC-006**: Um leitor sem formação jurídica encontra, na Política, para que serve cada dado e
  como excluir a conta em até 2 minutos.

## Assumptions

- Depende da 005 (cadastro, login, Google/Apple, contas lembradas), da 010 (perfil), da 007 e da
  011 (regras do cartão), da 018 (salvar e compartilhar arquivos, já com exceção no princípio X),
  da 001 e da 002 (contrato e servidor) e da 004 (erros). Entra como **021**, sem renumerar, em
  duas partes: **021-A** (textos, aceite, rodapé) na onda 2, com a 005, e **021-B** (seção no
  perfil, baixar dados, excluir conta) na onda 6, com a 010 (ver `specs/ONDAS.md`).
- Os textos são de demonstração e **não são aconselhamento jurídico**; um app real precisaria de
  revisão por um profissional e de um encarregado de dados (DPO) real.
- O controlador e o contato são fictícios, ligados à loja fictícia da Praça dos Girassóis.
- O formato do arquivo exportado (ex.: JSON legível, com um resumo em texto) fica para o plano;
  não exige pacote novo além do de salvar/compartilhar da 018.
- Consentimentos separados por finalidade (ex.: marketing) não existem porque o app não faz
  marketing; se surgirem, entram como novos aceites opcionais.
- O README deve ganhar, na entrega, a seção de Termos/Privacidade e o aviso de projeto de estudo.
