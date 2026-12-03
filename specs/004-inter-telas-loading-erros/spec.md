# Feature Specification: Inter Telas: Loading e Erros Previstos

**Feature Branch**: `004-inter-telas-loading-erros` (sem branch git; diretório `specs/004-inter-telas-loading-erros`)

**Created**: 2026-11-27

**Status**: Draft

**Onda**: 1 — ver [ONDAS.md](../ONDAS.md)

**Padrão visual**: prévia 04, grupo 5 (telas de estado) e o café fumegante do grupo 1 (Launch) — ver [ONDAS.md](../ONDAS.md), regra 8

**Input**: User description: "Adicionar as inter telas como uma nova spec: telas de loading com
a animação de café fumegante e as telas de erro previstas."

> **Divisão com a spec 003** (decisão do usuário em 2026-11-27): a **003** define o **visual**
> (os componentes de tela de estado e as animações substituíveis). Esta **004** define **onde e
> quando** cada inter tela aparece: em qual fluxo, disparada por qual situação ou código de erro
> do contrato (001), com qual texto e qual ação. Nada do visual é redefinido aqui.
>
> **Nota de 2026-11-27 (clarificação da spec 003):** o resultado do pagamento (aprovado,
> recusado e estornado) passou a ocupar a **tela inteira**, sem cabeçalho, barra de navegação ou
> carrinho lateral, e não avança sozinho: cada tela tem **dois botões** (ver o catálogo em
> FR-005). O visual (líquido, fumaça e animação de saída) está na 003.
>
> **Nota de 2026-11-27 (clarificação da spec 003):** "sem internet" no aparelho do cliente virou
> uma inter tela própria (`no_internet`), separada do "fora do ar" do servidor (`server_down`).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Loading padronizado com o café fumegante (Priority: P1)

Sempre que o cliente espera por algo que bloqueia a tela (abrir o app, entrar, criar conta,
carregar a Home, abrir um café, enviar o pedido, processar o pagamento), aparece o mesmo loading
do café fumegante, com uma frase do contexto ("Entrando…", "Preparando seu cardápio…",
"Processando pagamento…").

**Why this priority**: o loading aparece em todos os fluxos; padronizar evita telas em branco e
spinners diferentes em cada lugar.

**Independent Test**: percorrer os fluxos da tabela de loading (FR-002) com o servidor lento de
propósito e conferir em cada um o café fumegante e a frase certa.

**Acceptance Scenarios**:

1. **Given** uma espera que bloqueia a tela, **When** ela passa de 300 ms, **Then** aparece o
   loading do café fumegante com a frase do contexto.
2. **Given** uma resposta em menos de 300 ms, **When** ela chega, **Then** nenhum loading
   aparece (para não "piscar").
3. **Given** o loading exibido, **When** a resposta chega, **Then** ele fica visível por no
   mínimo 600 ms no total, para a transição ser suave.
4. **Given** uma atualização parcial (ex.: recalcular o resumo do pedido, carregar mais
   avaliações), **When** ela acontece, **Then** aparece a versão compacta do café fumegante só
   naquela área, sem bloquear a tela inteira.

---

### User Story 2 - Cada erro previsto tem sua inter tela (Priority: P1)

Quando algo dá errado, o cliente vê a resposta certa para a situação: tela inteira para o que
impede seguir (fora do ar, café inexistente, erro inesperado), mensagem no próprio campo para
erros de digitação, aviso para sessão expirada. A resposta de cada erro previsto está no
catálogo (FR-005).

**Why this priority**: sem um catálogo, cada tela trata os erros de um jeito, e alguns acabam
sem tratamento nenhum.

**Independent Test**: provocar cada erro da tabela do catálogo (com os dados de demonstração e
o servidor) e conferir o tipo de inter tela, o texto e a ação.

**Acceptance Scenarios**:

1. **Given** cada código de erro do contrato, **When** o servidor o devolve, **Then** o app
   mostra exatamente a inter tela, o texto e a ação definidos no catálogo.
2. **Given** um erro que não está no catálogo, **When** ele ocorre, **Then** aparece a tela de
   erro inesperado (café derramado).
3. **Given** um erro de campo (validação), **When** ele ocorre, **Then** a mensagem aparece no
   campo, e não em tela inteira.

---

### User Story 3 - Prioridade e recuperação (Priority: P2)

Se vários problemas acontecem juntos, o cliente vê só o mais importante, e toda inter tela de
erro tem uma ação que leva de volta a um ponto útil, repetindo a operação ou voltando para uma
tela segura.

**Why this priority**: evita telas de erro empilhadas e becos sem saída.

**Independent Test**: com o servidor fora do ar e a sessão expirada ao mesmo tempo, ver só o
aviso de fora do ar; ao religar, tocar em "Tentar novamente" e cair no login por sessão
expirada.

**Acceptance Scenarios**:

1. **Given** dois erros ao mesmo tempo, **When** eles ocorrem, **Then** aparece só o de maior
   prioridade (FR-008).
2. **Given** uma inter tela de erro, **When** o cliente toca na ação, **Then** a operação é
   repetida ou ele vai para o destino definido no catálogo, sem perder o carrinho.
3. **Given** a mesma falha repetida, **When** o cliente tenta de novo várias vezes, **Then** a
   inter tela não se duplica e a ação continua disponível.

### Edge Cases

- O erro chega enquanto o loading ainda está no tempo mínimo: o loading termina e o erro
  aparece em seguida, sem sobreposição.
- O cliente sai da tela durante o loading: a resposta tardia é descartada e nenhuma inter tela
  aparece em outra tela.
- Falha em uma parte não essencial (avaliações, indicação do dia, foto do entregador): só aquela
  parte mostra o erro compacto (ou fica oculta), e o resto da tela funciona.
- O popup da indicação do dia falha: não aparece nada (falha silenciosa).
- Erro durante o pagamento: segue o resultado do pagamento (recusado/estornado), nunca o erro
  genérico, para não deixar dúvida se houve cobrança.
- O mapa não carrega: o endereço e o status aparecem em texto (fallback da spec 008).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Todo loading que bloqueia a tela MUST usar a animação `coffee_steaming` (spec
  003) com uma frase de contexto; atualizações parciais MUST usar a versão compacta.
- **FR-002**: O loading MUST aparecer nos fluxos abaixo, com estas frases:

  | Fluxo | Quando | Frase | Tipo |
  |---|---|---|---|
  | Launch | Verificando a sessão | "Preparando seu café…" | Tela inteira |
  | Login / Google / Apple | Enviando credenciais | "Entrando…" | Tela inteira |
  | Criar conta | Criando e confirmando o e-mail | "Confirmando e-mail…" | Tela inteira |
  | Home | Primeira carga do cardápio | "Preparando seu cardápio…" | Tela inteira |
  | Home | Trocar categoria | — | Compacto na grade |
  | Busca (031) | Buscar ou carregar mais resultados | — | Compacto na lista |
  | Catálogo (031) | Abrir, trocar a categoria ou carregar mais | — | Compacto na lista |
  | Boas-vindas / tela de senha (005) | "Entrar" (retomar a sessão ou conferir a senha) | "Entrando…" | Tela inteira |
  | Recuperar senha (005) | Pedir o código / trocar a senha | "Enviando código…" / "Trocando a senha…" | Tela inteira |
  | Detalhes | Abrir um café | "Moendo os grãos…" | Tela inteira |
  | Detalhes | Carregar mais avaliações | — | Compacto na lista |
  | Carrinho / Pedido | Recalcular o resumo | — | Compacto no resumo |
  | Pedido | Enviar o pedido | "Enviando seu pedido…" | Tela inteira |
  | Pagamento | Aguardando o banco | "Processando pagamento…" | Tela inteira |
  | Detalhamento do pedido (016) | Abrir o pedido | "Carregando seu pedido…" | Tela inteira |
  | Detalhamento do pedido (016) | "Recebi meu café" | — | Compacto no botão |
  | Cancelar pedido (017) | Enviando o cancelamento | "Cancelando seu pedido…" | Tela inteira |
  | Cancelar pedido (017) | Solicitar reembolso | — | Compacto no botão |
  | Detalhamento do pedido (018) | Baixar comprovante ou nota | — | Compacto no botão |
  | Avaliação do pedido (019) | Enviar avaliação | — | Compacto no botão |
  | Notificações (020) | Abrir a lista | "Carregando seus avisos…" | Tela inteira |
  | Notificações (020) | Atualizar o contador do sino | — | Nenhum (o sino mantém o último número) |
  | Termos (021) | Abrir Termos, Política ou Créditos | "Carregando…" | Tela inteira |
  | Conta (021) | Baixar meus dados | "Preparando seus dados…" | Tela inteira |
  | Conta (021) | Excluir minha conta | "Excluindo sua conta…" | Tela inteira |
  | Promoções (022) | Abrir a tela de promoções ou "Meus cupons" | "Buscando promoções…" | Tela inteira |
  | Pedido (022) | Aplicar ou remover cupom | — | Compacto no botão |
  | Detalhes do café (023) | Recalcular o preço com a personalização | — | Compacto no preço |
  | Painel de ADM (024–027) | Abrir o painel, listas, dashboard ou status | "Carregando o painel…" | Tela inteira |
  | Painel de ADM (024–027) | Salvar (produto, cupom, taxa, decisão, ação de conta ou de avaliação) | — | Compacto no botão |
  | Painel do entregador (028) | Abrir listas, pegar entrega, "Cheguei" e marcações | — | Compacto no botão |
  | Chat (029) | Enviar mensagem | "Enviando…" na própria mensagem | Nenhum (a mensagem mostra a situação) |
  | Mapa | Carregar o mapa ou o rastreio | "Localizando seu pedido…" | Tela inteira |
  | Perfil | Enviar a foto | — | Compacto no avatar |

- **FR-003**: O loading MUST NOT aparecer em esperas de menos de 300 ms e, quando aparecer, MUST
  ficar visível por no mínimo 600 ms. **Exceção (decisão do dono, 2026-12-02):** o envio do pedido ("Fazer
  pedido", "Enviando seu pedido…") mostra o café fumegante **na hora** e por no mínimo **1,2 s**,
  mesmo com o servidor rápido, para o cliente sempre ver o pedido sendo preparado.
- **FR-004**: Esperas acima do tempo limite (~~15 s~~ → **10 s**, 2026-12-02, para cumprir o aviso em até
  10 s da 002, SC-005) MUST ser tratadas como falha de conexão
  (aviso de fora do ar).
- **FR-005**: O app MUST seguir este catálogo de erros previstos. Os códigos vêm do contrato
  (spec 001), e os nomes finais são confirmados no plano dele:

  | Situação / código | Inter tela | Texto | Ação |
  |---|---|---|---|
  | Aparelho sem internet (nenhuma rede Wi-Fi ou de dados disponível) | Tela inteira **sem internet** (`no_internet`) | "Sem conexão com a internet" / "Verifique o Wi-Fi ou os dados móveis." | Automática: quando a rede volta, repete a operação e leva à tela que o cliente tentava abrir; "Tentar novamente" disponível enquanto isso |
  | Aparelho com internet, mas o servidor não responde: tempo esgotado, `5xx`, `network_error` | Tela inteira **fora do ar** (`server_down`) | "Estamos fora do ar" / "Nosso servidor não responde. Tente novamente em instantes." (nunca dizer que o servidor está desligado; ver FR-015) | Tentar novamente (repete): se o servidor responder, o letreiro liga e o café passa até o destino; se não, o letreiro tenta ligar, dá choque e apaga (FR-014) |
  | `401 unauthorized` (sessão inválida/expirada) | Aviso e ida à **tela de senha** da conta lembrada (005, US5) | "Sessão expirada. Entre novamente." | Digitar a senha (ou autorizar no Google/Apple) |
  | Código de recuperação inválido, vencido ou já usado (005) | Mensagem no campo do código | "Código inválido ou vencido. Peça um novo." | Pedir novo código |
  | Novo código pedido antes de 60 s (005) | Mensagem abaixo do botão | "Aguarde X segundos para pedir outro código." | — |
  | `401 invalid_credentials` | Mensagem no formulário | "Usuário ou senha incorretos." | — |
  | `429 account_locked` (conta bloqueada por tentativas) | Mensagem no formulário | "Muitas tentativas. Tente novamente em X minutos." (X de `details.retryAfterSeconds`, arredondado para cima; o mesmo texto para qualquer e-mail) | — |
  | `429 too_many_attempts` (limite por IP, 005) | Mensagem no formulário | O mesmo texto do `account_locked`: "Muitas tentativas. Tente novamente em X minutos." | — |
  | `400 validation_error`, senha fraca | Mensagem no campo | Texto do campo | — |
  | E-mail ou usuário já em uso | Mensagem no campo | "Este e-mail/usuário já está em uso." | — |
  | `404 product_not_found` / café indisponível | Tela inteira **copo vazio** (`cup_empty`) | "Este café está indisponível." | Voltar ao cardápio: o copo se enche de café e o café passa até o cardápio (FR-014) |
  | Rota/página inexistente (`404 not_found`) | Tela inteira **copo vazio** | "Esta página não existe." | Ir para o início |
  | `404 order_not_found` | Tela inteira **copo vazio** | "Não encontramos este pedido." | Ir para o início |
  | `400 empty_cart` | Estado vazio do carrinho | "Seu carrinho está vazio." | Ver cardápio |
  | `422 invalid_item` / `invalid_size` | Mensagem no carrinho, com o item destacado | "Este item não está mais disponível nesse tamanho." | Remover ou trocar |
  | `422 address_required` / fora da área | Mensagem no endereço | "Informe um endereço dentro da área de entrega." | Escolher no mapa |
  | Ponto sem trajeto possível (008) | Mensagem no mapa | "Não encontramos um caminho até esse ponto. Escolha outro." | Escolher outro ponto |
  | CEP com formato inválido (014) | Mensagem no campo CEP (no app, sem consultar o servidor) | "Informe um CEP com 8 dígitos." | Corrigir |
  | CEP inexistente (014) | Mensagem no campo CEP | "CEP não encontrado. Confira os números." | Corrigir |
  | CEP ou ponto de outra cidade (014) | Mensagem no campo CEP / no mapa | "Entregamos apenas em Palmas - TO." / "Esse ponto fica fora de Palmas. Ajuste o pino." | Corrigir / ajustar o pino |
  | Quadra ou lote ausentes (014) | Mensagem no campo | "Informe a quadra." / "Informe o lote." | Corrigir |
  | Serviço de CEP gratuito não responde (014); o servidor do app está bem | **Sem tela de erro**: plano B (o cliente preenche rua e setor, pino obrigatório); **não** é a tela de fora do ar | — | Continuar |
  | Conta sem endereço tentando finalizar o pedido (014) | Aviso no carrinho, "Fazer pedido" desativado | "Cadastre seu endereço para finalizar o pedido." | Cadastrar endereço |
  | Serviço de mapa gratuito não responde ou limite atingido (008); o servidor do app está bem | **Mapa simplificado** (plano B da 008), com aviso discreto; **não** é a tela de fora do ar | "Mapa simplificado: o serviço de mapa não responde no momento." | Tentar de novo (no aviso) |
  | Pagamento aprovado | **Resultado do pagamento** em tela inteira (`payment_success`) | "Compra concluída!" | Acompanhar pedido (vai ao detalhamento do pedido, 016) · Voltar ao cardápio |
  | Pagamento recusado | **Resultado do pagamento** em tela inteira (`payment_failure`) | "Não foi possível realizar a transação." | Tentar outra forma · Voltar ao cardápio |
  | Pagamento estornado | **Resultado do pagamento** em tela inteira (`payment_failure`) | "Não foi possível concluir o pedido. O valor foi estornado." | Voltar ao carrinho · Voltar ao cardápio |
  | Pix expirado sem pagamento (015) | **Resultado do pagamento** em tela inteira (`payment_failure`) | "O Pix expirou. Nenhum valor foi cobrado." | Gerar novo Pix · Voltar ao carrinho |
  | Falha ao copiar o código Pix (015) | Mensagem curta na tela do Pix | "Não foi possível copiar. Toque e segure o código para copiar." | Copiar à mão |
  | Falha ao atualizar o status com o detalhamento do pedido já aberto (016); o servidor voltou a responder depois | **Sem tela de erro**: mantém o último status | "Não foi possível atualizar agora." (aviso discreto) | Automática na próxima atualização |
  | Cliente ausente, aguardando nova tentativa (016, 028) | Aviso no lugar da etapa, no detalhamento | "O entregador não encontrou você no endereço. Ele vai tentar de novo em breve." | — |
  | Pedido cancelado na entrega: cliente ausente, por decisão do ADM (016, 025; ~~não atendeu~~ virou ausente) | No lugar das barras, no detalhamento do pedido | "Não encontramos você no endereço. O valor foi estornado." | Voltar ao cardápio |
  | Pedido recusado na porta (016) | No lugar das barras, no detalhamento do pedido | "Pedido recusado. Consulte nossas políticas de reembolso." | Voltar ao cardápio |
  | Forma de pagamento não aceita (007, FR-003: só Pix, crédito e débito) | Mensagem no pagamento | "Escolha Pix ou cartão para pagar." | Escolher Pix ou cartão |
  | Pedido cancelado pelo cliente (017) | Tela inteira **pedido cancelado** (`order_cancelled`) | "Pedido cancelado com sucesso." | Ver pedido · Voltar ao cardápio |
  | Cancelamento recusado: o pedido já saiu para entrega (017) | Mensagem na janela de confirmação | "Seu pedido já saiu para entrega e não pode mais ser cancelado." | Fechar |
  | Banco simulado não processou o reembolso (017) | Mensagem no detalhamento do pedido | "Não foi possível processar o reembolso agora. Tente mais tarde." | Tentar de novo |
  | Nota fiscal ainda em processamento (018) | Mensagem curta no botão "Nota fiscal" | "A nota está sendo emitida. Tente de novo em instantes." | — |
  | Falha ao baixar comprovante ou nota: sem internet ou servidor sem resposta (018) | Mensagem curta, **sem** tela inteira (o pedido continua visível) | "Não foi possível baixar agora." / "Sem conexão. Tente baixar de novo." | Tentar de novo |
  | Sem espaço ou sem permissão para salvar o arquivo (018) | Mensagem curta | "Não foi possível salvar. Use Compartilhar." | Compartilhar |
  | Avaliar café que o cliente não comprou (019) | Mensagem nos detalhes do café | "Só quem comprou pode avaliar." | — |
  | Comentário da avaliação acima de 250 caracteres (019) | Mensagem no campo | "O comentário pode ter até 250 caracteres." | Corrigir |
  | Falha ao atualizar o contador do sino (020) | Nenhuma: o sino mantém o último número | — | Tenta de novo sozinho na próxima busca |
  | Lista de notificações vazia (020) | Estado vazio na lista | "Nenhuma notificação por aqui." | — |
  | Cadastro sem aceite dos termos (021) | Botão desativado e dica | "Aceite os termos para continuar." | Marcar a caixa |
  | Versão nova dos termos (021) | Tela "Atualizamos nossos termos" antes da Home | Resumo das mudanças | Aceitar e continuar / Agora não (sai) |
  | Exportação pedida há menos de 1 hora (021) | Mensagem curta | "Você já baixou seus dados há pouco. Tente de novo em alguns minutos." | — |
  | Excluir conta com pedido em andamento (021) | Mensagem no diálogo | "Você tem um pedido em andamento. Espere a entrega ou cancele o pedido antes de excluir a conta." | Ver pedido |
  | Senha ou "EXCLUIR" incorretos na confirmação (021) | Mensagem no campo | "Confirmação incorreta." | Corrigir |
  | Cupom recusado (022): não encontrado, expirado, não começou, já usado, valor mínimo, sem cafés participantes | Mensagem no campo do cupom | As mensagens da 022, FR-007 | Corrigir ou remover |
  | Cupom saiu porque o carrinho mudou ou venceu (022) | Aviso curto no resumo | "O cupom X saiu: …" (motivo) | — |
  | Muitos códigos inválidos (022) | Mensagem no campo | "Muitas tentativas. Tente de novo mais tarde." | Usar "Meus cupons" |
  | Nenhuma promoção ativa (022) | Estado vazio na tela | "Nenhuma promoção agora. Volte em breve!" | Voltar ao cardápio |
  | Busca sem resultado (031) | Estado vazio na lista | "Nenhum café encontrado" · "Tente outro nome ou veja o catálogo" | Ver catálogo |
  | Categoria sem cafés disponíveis (031) | Estado vazio no catálogo | "Nenhum café deste tipo no momento" | Ver todos |
  | Foto de perfil grande ou de formato não aceito (005, `413`/`415`) | Mensagem abaixo da foto | "Use uma foto JPG ou PNG de até 5 MB." | Escolher outra |
  | Adicional ou opção indisponível (023) | Aviso curto no carrinho | "O adicional X acabou e saiu do seu Y." | — |
  | Observação acima de 100 caracteres (023) | Mensagem no campo | "A observação pode ter até 100 caracteres." | Corrigir |
  | Função de ADM chamada sem papel ADM (024) | Tela inteira de erro "não encontrado" (sem revelar a função) | "Página não encontrada." | Voltar |
  | Senha do ADM incorreta na confirmação (024) | Mensagem no campo | "Senha incorreta." | Corrigir |
  | Conta ADM tentando Google/Apple ou entrada rápida (024) | Mensagem no login | "Contas ADM entram só com senha." (sem senha: "… Enviamos um código para você criar a sua.") | Entrar com senha |
  | Painel do entregador fora do celular (028) | Tela de aviso | "O painel do entregador funciona só no celular." | — |
  | Entregador tenta a 4ª entrega (028) | Mensagem na lista | "Você já tem 3 entregas. Conclua uma antes de pegar outra." | — |
  | Pedido já pego por outro entregador (028) | Mensagem na lista | "Outro entregador já pegou este pedido." | Atualizar a lista |
  | Localização negada ou GPS desligado (028) | Aviso no mapa do entregador | "Ligue a localização para ser guiado." | Abrir as configurações |
  | Suspender ou remover entregador com entregas (026) | Mensagem no diálogo | "Este entregador tem entregas em andamento. Passe-as para outro entregador antes." | — |
  | Chat antes de "Saiu para entrega" (029) | Botão desativado com dica | "O chat abre quando o pedido sair para entrega." | — |
  | Mensagem não enviada (sem internet ou servidor sem resposta) (029) | Na própria mensagem | "Não enviada" | Tentar de novo |
  | Mensagem depois do encerramento (029) | Mensagem no chat | "A conversa foi encerrada." | — |
  | Muitas mensagens seguidas (029) | Mensagem no campo | "Aguarde um pouco para enviar." | — |
  | Perfil em análise tentando entrar (030) | Tela inteira **perfil em análise** (`account_review`: café neutro com uma chave mexendo) | "Seu perfil está em análise" / "Estamos revisando sua conta. Tente entrar de novo mais tarde." | Voltar ao login · Tentar de novo |
  | Perfil bloqueado (suspenso, 026) tentando entrar (030; ~~mensagem "Sua conta está suspensa…" no login~~) | Tela inteira **perfil bloqueado** (`account_blocked`: café triste atrás das grades) | "Seu perfil foi bloqueado" / "Motivo: <motivo>." | Voltar ao login |
  | Suspender ou tornar ADM com pedido em andamento (026) | Mensagem no diálogo | "Esta conta tem um pedido em andamento. Espere a conclusão ou o cancelamento." | — |
  | Remover o último ADM (026) | Mensagem no diálogo | "O sistema precisa de ao menos um ADM." | — |
  | Pedido da fila já revisado por outro ADM (025) | Mensagem na tela | "Este pedido já foi revisado por <ADM> às HH:MM." | Voltar à fila |
  | Taxa ou preço fora dos limites (025) | Mensagem no campo | "Use um valor entre X e Y." | Corrigir |
  | Foto de perfil inválida ou grande demais | Mensagem no avatar | "Use uma foto JPG ou PNG de até 5 MB." | Escolher outra |
  | `0 timeout`, `503 service_unavailable` (onda 1, research B6) | Tela inteira **fora do ar** (`server_down`) | O da linha "servidor não responde" | Tentar novamente |
  | `500 internal_error`, `405 method_not_allowed`, `413 payload_too_large`, `415 unsupported_media_type` (research B6) | Tela inteira **erro** (`coffee_spilled`) | "Algo deu errado." | Tentar novamente |
  | `422 product_unavailable` (research B6) | Tela inteira **copo vazio** (`cup_empty`) | "Este café está indisponível." | Voltar ao cardápio |
  | `422 invalid_payment_method` (research B6) | Mensagem no pagamento | "Escolha Pix ou cartão para pagar." | Escolher Pix ou cartão |
  | `403 demo_disabled` (research B6; só demonstração) | Mensagem curta | "Função de demonstração desligada." | — |
  | `422 idempotency_key_reused` (001 R11 L1; só com defeito do app) | Tela inteira **erro** (`coffee_spilled`) | "Algo deu errado." | Voltar ao carrinho (o app gera uma chave nova ao revisar o pedido) |
  | Qualquer outro erro não previsto | Tela inteira **erro** (`coffee_spilled`) | "Algo deu errado." | Tentar novamente: se der certo, o café volta para a xícara, ela se levanta e o café passa até o destino; se falhar, a xícara se levanta, balança e cai de novo (FR-014) |

- **FR-006**: Todo código de erro do contrato (spec 001) MUST ter uma linha no catálogo; um
  código novo no contrato MUST atualizar o catálogo na mesma entrega.
- **FR-007**: Textos técnicos (código HTTP, stack, nomes internos) MUST NOT aparecer ao cliente.
- **FR-008**: Prioridade quando há mais de um erro: sem internet > fora do ar > sessão expirada >
  resultado de pagamento > não encontrado > erro de campo/formulário > erro parcial.
- **FR-009**: Inter telas de erro MUST NOT se empilhar; um erro novo substitui o anterior.
- **FR-010**: Toda inter tela de erro em tela inteira MUST ter uma ação que repete a operação ou
  leva a um destino seguro, sem descartar o carrinho nem a sessão válida.
- **FR-011**: Falhas em partes não essenciais (avaliações, indicação do dia, foto do
  entregador) MUST ficar restritas àquela parte.
- **FR-012**: Os textos das inter telas MUST vir da ViewModel da cena (constitution, princípio
  II) e ficar reunidos em um único lugar, para revisão.
- **FR-013**: O catálogo de loading e de erros MUST estar documentado em `docs/INTER_TELAS.md` e
  citado no README e no `docs/API.md` (coluna "inter tela" na tabela de erros).
- **FR-014**: Nas telas de erro em tela inteira (fora do ar, algo deu errado, café indisponível),
  a ação de recuperação MUST ser animada (visual na 003, sessão 2026-12-02):
  - **Deu certo:** a animação de recuperação da tela e, quando ela termina, o **café passa pela
    tela** até o destino (a tela que o cliente tentava abrir, ou o cardápio).
  - **Falhou de novo** (mesmo erro): a animação de falha da tela, **sem trocar de cena**; o
    botão continua disponível. Se o erro mudar (ex.: a internet caiu), vale a prioridade da FR-008.
  - Enquanto a animação roda, novos toques no botão são ignorados.
  - O café passando é a troca de cena padrão **só** destas telas e da validação do pagamento;
    não é a transição do app inteiro (que segue a 013).
- **FR-015**: Os textos sobre o servidor MUST dizer que ele **não responde** ou está
  **indisponível** (ex.: "Nosso servidor não responde.", "Servidor indisponível.") e MUST NOT dizer
  que ele está **desligado** ("desligou", "está desligado", "caiu"), porque o app não sabe a causa
  (decisão do usuário, 2026-12-02).

### Key Entities

- **Inter tela de loading**: fluxo, gatilho, frase, tipo (tela inteira ou compacto).
- **Erro previsto**: situação ou código do contrato, tipo de inter tela, texto, ação,
  prioridade.
- **Ação de recuperação**: repetir a operação ou navegar para um destino seguro.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% dos códigos de erro do contrato têm entrada no catálogo.
- **SC-002**: 100% dos fluxos da tabela de loading mostram o café fumegante com a frase certa.
- **SC-003**: 0 telas em branco ou spinners fora do padrão durante esperas nos fluxos do
  protótipo.
- **SC-004**: 0 mensagens técnicas visíveis ao cliente em uma rodada provocando todos os erros
  do catálogo.
- **SC-005**: Em teste com usuários, 90% sabem o que fazer em seguida em cada tela de erro sem
  ajuda.
- **SC-006**: Nenhuma inter tela de erro aparece empilhada sobre outra em 100% dos cenários de
  erro combinado.

## Assumptions

- Depende da 001 (códigos de erro), da 002 (detecção de fora do ar) e da 003 (componentes e
  animações). Todas as features seguintes usam este catálogo; as linhas de cada spec entram na
  onda dela (ver `specs/ONDAS.md`, regra 3).
- Os limites de 300 ms (não mostrar), 600 ms (mínimo) e 10 s (tempo limite; ~~15 s~~, 2026-12-02) seguem padrões de
  mercado e as specs 002/003, e podem ser ajustados no plano.
- Os códigos novos (bloqueio, e-mail em uso, fora da área etc.) são nomeados no plano da 001; o
  catálogo usa as situações e é atualizado com os nomes finais.
- O processamento do pagamento passa a usar o café fumegante (FR-001), em vez do spinner
  mostrado na prévia `visual-nao-implementado-01`.
