# Inter telas — loading e erros previstos (spec 004, ondas 1 a 4)

O **visual** (café fumegante, xícara derramada, letreiro, Wi-Fi de vapor, copo vazio, café
passando) é do Design System (spec 003, [ASSETS.md](ASSETS.md)). Este documento é o **onde e
quando**: que loading cada fluxo mostra, que inter tela cada erro mostra, a prioridade entre elas
e como o app sabe se está **sem internet** ou com o **servidor fora do ar**.

Código: `lib/app/inter_screens/`
- `inter_screen_texts.dart`: **todos** os textos de loading e erro, num só lugar (FR-012);
- `error_catalog.dart`: código → inter tela (tipo, animação, texto, ação, prioridade);
- `loading_gate.dart`: tempos do loading (300/600 ms);
- `inter_screen_controller.dart`: mixin das ViewModels (`runBlocking`, `runCompact`, `retry`,
  prioridade, consultas na tela sem internet);
- `inter_screen_host.dart`: mostra a inter tela por cima da cena.

## Loading (FR-001 a FR-004)

- Só aparece se a espera passar de **300 ms** (não "pisca"); quando aparece, fica pelo menos
  **600 ms**, e o resultado só é mostrado depois disso.
- **Exceção:** o envio do pedido aparece na hora e fica no mínimo **1,2 s** (`LoadingGate.placeOrder`,
  decisão de 2026-12-02).
- Sem resposta em **10 s** (tempo limite do `HttpApiClient`) → fora do ar.
- Para ver o loading de propósito, suba o servidor com `SERVER_DEBUG_DELAY_MS=1500` (só com
  `DEMO_MODE=true`; ver o README, seção "Servidor de demonstração").

| Fluxo | Quando | Frase | Tipo |
|---|---|---|---|
| Launch | Verificando a sessão | "Preparando seu café…" | Tela inteira |
| Login | Enviando credenciais | "Entrando…" | Tela inteira |
| Home | Primeira carga do cardápio | "Preparando seu cardápio…" | Tela inteira |
| Home | Trocar categoria | — | Compacto na grade |
| Detalhes | Abrir um café | "Moendo os grãos…" | Tela inteira |
| Pedido | Recalcular o resumo | — | Compacto no resumo |
| Pedido | Enviar o pedido | "Enviando seu pedido…" | Tela inteira |
| Acompanhamento | Abrir o pedido | "Localizando seu pedido…" | Tela inteira |
| Acompanhamento | Atualizar o status | — | Compacto (botão "Atualizando...") |

Onda 2 (005, 021-A, 014-A):

| Fluxo | Quando | Frase | Tipo |
|---|---|---|---|
| Cadastro | Criar a conta | "Criando sua conta…" | Tela inteira |
| Cadastro | Confirmação simulada do e-mail | "Confirmando e-mail…" → "E-mail confirmado" (cada etapa ≥ 600 ms) | Tela inteira |
| Boas-vindas | "Entrar" (sessão válida) ou Google/Apple | "Entrando…" | Tela inteira |
| Senha | Entrar com a senha | "Entrando…" | Tela inteira |
| Recuperar senha | Pedir o código | "Enviando o código…" | Tela inteira |
| Recuperar senha | Trocar a senha | "Trocando a senha…" | Tela inteira |
| Aceite dos termos / documento legal | Abrir o texto | "Abrindo o documento…" | Tela inteira |
| Aceite dos termos | Aceitar | "Salvando seu aceite…" | Tela inteira |
| Endereço | Buscar o CEP | — | Compacto no campo do CEP |
| Endereço | Salvar | "Salvando seu endereço…" | Tela inteira |

Onda 3 (006, 031):

| Fluxo | Quando | Frase | Tipo |
|---|---|---|---|
| Detalhes | Carregar as avaliações e "Ver mais" | — | Compacto na seção; se falhar, só a seção mostra "Não foi possível carregar as avaliações." com "Tentar novamente" |
| Favoritos | Abrir a tela | "Buscando seus favoritos…" | Tela inteira |
| Favoritos e Detalhes | Gravar o coração | — | Nenhum (atualização otimista); falha → aviso "Não foi possível salvar o favorito." |
| Home | Indicação do dia | — | Nenhum (segundo plano; falha silenciosa) |
| Busca | Buscar e a próxima página | — | Compacto no topo e no fim da lista |
| Busca | Sem resultado | "Nenhum café encontrado" com "Ver catálogo" | Estado vazio |
| Catálogo | Abrir | "Abrindo o catálogo…" | Tela inteira |
| Catálogo | Trocar categoria e a próxima página | — | Compacto |
| Catálogo | Categoria vazia | "Nenhum café deste tipo no momento" com "Ver todos" | Estado vazio |

As outras linhas da FR-002 (pagamento, notificações, ADM…) entram nas ondas das specs delas, com
o mesmo mecanismo.

## Catálogo de erros da onda 1 (FR-005, FR-006)

Todo código de erro do contrato (1.1.0) tem uma linha (conferido por
`test/app/inter_screens/error_catalog_test.dart`, que lê `packages/api_contract/openapi.yaml`).
Código desconhecido → **erro inesperado**.

| Código | Inter tela | Texto | Ação |
|---|---|---|---|
| sem internet no aparelho (`no_internet`, gerado no app) | Tela inteira **sem internet** (`no_internet`) | "Sem conexão com a internet" / "Verifique o Wi-Fi ou os dados móveis." | Automática quando a rede volta; "Tentar novamente" consulta na hora |
| `network_error`, `timeout`, `503 service_unavailable`, outro `5xx` sem código | Tela inteira **fora do ar** (`server_down`) | "Estamos fora do ar" / "Nosso servidor não responde. Tente novamente em instantes." | Tentar novamente (animado) |
| `401 unauthorized` | Aviso "Sessão expirada. Entre novamente." e ida ao **login** | — | Entrar de novo (apaga só a sessão; o carrinho fica) |
| `401 invalid_credentials` | Mensagem no formulário | "Usuário ou senha incorretos." | — |
| `429 account_locked` | Mensagem no formulário | "Muitas tentativas. Tente novamente em X minutos." (X de `details.retryAfterSeconds`, para cima; o mesmo texto para qualquer e-mail) | — |
| `400 validation_error` | Mensagem no campo | Texto do campo | — |
| `400 empty_cart` | Estado vazio do carrinho | "Seu carrinho está vazio." | Ver cardápio |
| `404 product_not_found`, `422 product_unavailable` | Tela inteira **copo vazio** (`cup_empty`) | "Este café está indisponível." | Voltar ao cardápio (o copo enche e o café passa) |
| `404 not_found` | Tela inteira **copo vazio** | "Esta página não existe." | Ir para o início |
| `404 order_not_found` | Tela inteira **copo vazio** | "Não encontramos este pedido." | Ir para o início |
| `422 invalid_item`, `invalid_size` | Mensagem no carrinho | "Este item não está mais disponível nesse tamanho." | Remover ou trocar |
| `422 address_required` | Mensagem no endereço | "Informe um endereço dentro da área de entrega." | — |
| `422 invalid_payment_method` | Mensagem no pagamento | "Escolha Pix ou cartão para pagar." | — |
| `403 demo_disabled` | Mensagem curta (só demonstração) | "Função de demonstração desligada." | — |
| `422 idempotency_key_reused` (só com defeito do app) | Tela inteira **erro** (`coffee_spilled`) | "Algo deu errado." | Voltar ao carrinho (chave nova ao revisar) |
| `500 internal_error`, `405 method_not_allowed`, `413 payload_too_large`, `415 unsupported_media_type`, qualquer outro | Tela inteira **erro** (`coffee_spilled`) | "Algo deu errado." | Tentar novamente (animado) |

### Onda 2 (contrato 1.1.0)

Os erros de formulário ficam na própria cena; só a sessão e os termos abrem algo por cima.

| Código | Inter tela | Texto | Ação |
|---|---|---|---|
| `401 invalid_credentials` (login por e-mail **ou** usuário) | Mensagem no formulário | "Usuário ou senha incorretos." (a mesma para conta inexistente) | — |
| `429 too_many_attempts` (limite por IP) | Mensagem no formulário | O mesmo texto do `account_locked`: "Muitas tentativas. Tente novamente em X minutos." | — |
| `401 session_expired` no meio do uso | Tela de senha **por cima** (ou a folha do Google/Apple) | — | Ao entrar, fecha e a ação que falhou se repete; sem conta lembrada, login completo |
| `401 session_expired` na boas-vindas | Tela de senha (ou a folha do provedor) | "Sua sessão terminou. Digite a senha para entrar." | — |
| `404 remembered_not_found` | Na abertura do app: nenhuma tela de erro, vai ao Onboarding. Em outra tela: mensagem curta | "Não encontramos uma conta lembrada neste aparelho." | — |
| `403 terms_acceptance_required` | Aceite dos termos **por cima** | "Atualizamos nossos termos. Aceite para continuar." | Aceitar (repete a ação) ou "Agora não" (sai da conta) |
| `409 terms_outdated` (cadastro ou aceite) | Mensagem no formulário; a caixa de aceite volta a ficar desmarcada | "Os termos foram atualizados. Leia a versão nova e aceite para continuar." | Ler a versão nova |
| `409 email_taken` | Mensagem no campo | "Este e-mail já tem conta. Entre ou recupere a senha." | — |
| `409 username_taken` | Mensagem no campo | "Este nome de usuário já está em uso. Escolha outro." | — |
| `401 invalid_grant` | Mensagem na tela | "Não foi possível entrar com essa conta. Tente de novo." | — |
| `403 staff_password_only` (024) | Mensagem no login (Google/Apple); na abertura do app e na boas-vindas, o aparelho esquece a conta e abre o login completo | "Contas ADM entram só com senha." (com `codeSent`: "... Enviamos um código para você criar a sua.") | — |
| `403 forbidden` (024) | Nas telas do Painel de ADM: apaga a sessão e volta ao login | "Acesso negado." | — |
| `403 reauth_required` (024, usado na 026) | Erro no campo de senha da ação sensível | "Confirme sua senha para continuar." | — |
| `400 invalid_code` (errado, vencido, usado ou esgotado) | Mensagem no campo | "Código inválido ou vencido. Peça um novo." | "Pedir outro código" (liberado depois de 60 s) |
| `413` / `415` na foto de perfil | Mensagem na foto (a conta não se perde) | "A foto passa de 5 MB. Escolha outra." / "Envie uma foto JPG ou PNG." | — |
| `400 invalid_cep` | Mensagem no campo | "Informe um CEP com 8 dígitos." | — |
| `404 cep_not_found` | Mensagem no campo | "CEP não encontrado. Confira os números." | — |
| `422 outside_service_area` | Mensagem no campo | "Entregamos apenas em Palmas - TO." | — |
| CEP pelo plano B (`source: fallback`) | Aviso no formulário | "Não conseguimos buscar a rua agora. Digite a rua e o setor." | — |

### Onda 4 (contrato 1.3.0, 007)

| Fluxo ou código | Loading / inter tela | Texto | Ação |
|---|---|---|---|
| "+" e "Comprar" (adicionar ao carrinho) | nenhum loading; o número da sacola muda com a resposta | sucesso: "Caffe Mocha (M) adicionado à sacola." | — |
| Painel lateral: abrir | compacto no painel; erro compacto | o texto do erro | "Tentar novamente" |
| Painel ou pedido: mudar quantidade | barra fina no painel | erro: mensagem curta | — |
| `422 quantity_limit` | Mensagem curta | "Cada item pode ter no máximo 20 unidades." | — |
| `422 cart_full` | Mensagem curta | "Seu carrinho já tem 30 itens diferentes." | — |
| `404 cart_line_not_found` | Mensagem curta; o carrinho é relido | "Este item não está mais no carrinho." | — |
| `422 invalid_customization` | Mensagem curta | "Essa personalização não está disponível para este café. Confira as escolhas." | — |
| Aviso `customization_removed` (carrinho, 023) | Mensagem curta no painel e no pedido | Texto do servidor, ex.: "O adicional Chantilly acabou e saiu do seu Caffe Mocha." | — |
| "Fazer pedido" | Tela inteira, café fumegante | "Processando pagamento…" | — |
| Resultado do banco | `PaymentResult` (003) em tela inteira | aprovado / recusado (motivo do banco) / estornado | ver a tabela da 003 |
| `409 total_changed` | Aviso no resumo, com o total novo | "Os valores mudaram. Confira o total antes de pagar." | Tocar de novo em "Fazer pedido" |
| `422 card_required` / CVV fora do formato | Mensagem no campo do CVV (antes de enviar) | "Digite os 3 ou 4 números do verso do cartão." | — |
| `404 card_not_found` | Mensagem curta; a lista de cartões é relida | "Este cartão não está mais salvo. Escolha outro." | — |
| `409 card_duplicate` (cadastro, 011-A) | Mensagem no campo do número | "Este cartão já está cadastrado." | — |
| `422 card_limit` (cadastro, 011-A) | Mensagem curta; no pagamento, "Adicionar cartão" já vem desativado com a explicação | "Você já tem 5 cartões. Remova um para adicionar outro." | — |
| `422 coupon_*` (cupom, 022-A) | Mensagem no campo da folha "Adicionar cupom"; o carrinho não muda | A do servidor (FR-007), ex.: "Este cupom expirou.", "Este cupom vale para pedidos a partir de R$ 20,00." | — |
| `400 validation_error` (código do cupom, 022-A) | Mensagem no campo | "Código inválido. Use só letras e números." | — |
| `429 too_many_attempts` (cupons, 022-A) | Mensagem no campo; os cupons de "Seus cupons" continuam funcionando | "Muitas tentativas. Tente de novo mais tarde." | — |
| Aviso `coupon_removed` (022-A) | Mensagem curta no pedido; o desconto some do resumo | "O cupom CAFE10 saiu: o pedido ficou abaixo de R$ 20,00." | — |
| `404 promotion_not_found` (022-A) | Mensagem na tela dos cafés da promoção | "Esta promoção não está mais valendo." | Voltar |
| Promoções vazias (022-A) | Estado vazio com o café fumegante parado no quadro final | "Nenhuma promoção agora. Volte em breve!" | "Ver cardápio" |
| `400 validation_error` (cadastro, 011-A) | Mensagem no campo (número, nome, validade, código) | Ex.: "Número de cartão inválido. Confira os dígitos.", "Cartão vencido." | — |
| Sem endereço na entrega | Aviso no painel e no pedido; "Fazer pedido" desativado | "Cadastre um endereço de entrega para pedir com entrega." | "Cadastrar endereço" |
| "Fazer pedido" com **Pix** (015) | **sem** loading de tela inteira nem os 15 s: o botão carrega e abre a tela do Pix, que é a própria espera (FR-012) | "Aguardando pagamento…", "Expira em 09:59", etiqueta "Demonstração" | — |
| Consulta do Pix (a cada 2 s e ao voltar ao app) | compacta; sem internet e fora do ar seguem por cima (004) | — | — |
| Pix pago / negado | `PaymentResult` aprovado / recusado (003) | os da 007 | os da 007 |
| Pix expirado | `PaymentResult` recusado | "O Pix expirou. Nenhum valor foi cobrado." | "Gerar novo Pix" + "Voltar ao carrinho" |
| "Escolher outra forma de pagamento" | Diálogo | "Escolher outra forma de pagamento? O Pix atual será cancelado." | "Escolher outra forma" / "Agora não" |
| Falha ao copiar | Mensagem curta; o código vira texto selecionável | "Não foi possível copiar. Toque e segure o código para copiar." | — |
| Pix valendo (`409 pending_payment` ou `Cart.pendingPayment`) | Aviso no painel e no pedido; "Fazer pedido" desativado | "Você tem um Pix aguardando pagamento" | "Ver Pix" |
| `409 pix_already_paid` / `pix_not_renewable` / `pix_not_awaiting`, `404 pix_not_found` | Mensagem curta | "Este Pix já foi pago." / "Este Pix não pode ser gerado de novo. Volte ao carrinho." / "Este Pix não está mais aguardando pagamento." / "Não encontramos o Pix deste pedido." | — |

Recuperação de senha: a resposta do pedido é sempre "Se existir uma conta, enviamos um código.",
exista a conta ou não. O aviso "Caixa de demonstração" só aparece quando a rota `/demo/inbox`
está ligada (`DEMO_MODE=true`).


### Onda 5 (contrato 1.4.0, 008)

| Situação | O que aparece |
|---|---|
| Serviço de mapa fora, lento ou sem imagens em 5 s | **Não é inter tela**: o acompanhamento mostra o mapa simplificado com "Mapa simplificado: o mapa real está indisponível agora." e "Tentar de novo" |
| `GET /orders/{id}/map` com erro | O acompanhamento continua; fica o último mapa ou o simplificado |
| Pedido de outra conta (`404 order_not_found`) | O mesmo copo vazio do acompanhamento ("Não encontramos este pedido.") |
| Pino sem caminho (`422 no_route`, 014-B) | Aviso no passo do mapa: "Não achamos um caminho até este ponto. Arraste o pino para a rua." e "Confirmar" desligado |
| Mapa fora no cadastro (014-B) | Sem inter tela: o endereço é salvo com o ponto pendente |
| Detalhamento: carregando (016) | Café fumegante com "Carregando seu pedido…" |
| Detalhamento: falha na consulta com a tela aberta | Sem inter tela: fica o último status com "Não foi possível atualizar agora." |
| Ação que não vale mais (`409 invalid_order_state`, 016) | Aviso "Esta ação não vale para o pedido agora. Atualize a tela." e o pedido é relido |
| Pedido na porta (016) | Animação `delivery_at_door` ("Seu café está na porta!") por cima da tela, uma vez |
| Já saiu (`409 cancel_not_allowed`, 017) | Aviso "Seu pedido já saiu para entrega e não pode mais ser cancelado." e o pedido é relido |
| Reembolso antes da hora (`409 refund_not_available`, 017) | Aviso "O reembolso ainda não está disponível. Aguarde um instante." |
| Comprovante sem pagamento aprovado (`409 receipt_not_available`, 018) | Aviso curto no botão e "Tentar de novo" (sem tela inteira) |
| Nota em processamento (`409 invoice_not_ready`, 018) | Aviso "A nota ainda está em processamento. Tente de novo em instantes." e a situação é relida |
| Falha ao baixar o comprovante ou a nota (018) | "Não foi possível baixar o arquivo." com "Tentar de novo"; loading compacto no botão (FR-015) |
| Café não recebido (`403 review_not_allowed`, 019) | "Só quem comprou pode avaliar." no formulário (e como aviso nos detalhes do café) |
| Pedido ainda não recebido (`409 order_not_received`, 019) | "Você poderá avaliar quando receber o pedido." |
| Avaliação sem nota ou comentário longo (019) | "Escolha de 1 a 5 estrelas." no formulário; o campo para em 250 caracteres; loading compacto no "Enviar avaliação"; uma falha mantém a nota e o texto |
| Lista de notificações (020) | "Buscando suas notificações…" (café fumegante, como toda carga de tela); vazia: "Nenhuma notificação por enquanto."; erros da 004 com "Tentar de novo"; "Ver mais" com loading compacto no fim da lista |
| Contador da aba "Notificações" (020) | Falha ao buscar mantém o último número, **sem** tela de erro (FR-013); `401` para a busca |
| Notificação que não existe mais (`404 notification_not_found`, 020) | "Esta notificação não existe mais. Atualize a lista." |
| Aviso curto no topo (020) | 4 s, tocável, só a mais recente com "+N"; não aparece na Home, na lista nem na tela do mesmo assunto; espera a pessoa sair do resultado do pagamento (tela inteira) |
| Perfil em análise (030, `403 account_under_review`) | Tela inteira `account_review`: "Seu perfil está em análise" / "Estamos revisando sua conta. Tente entrar de novo mais tarde."; "Tentar de novo" (só vindo do login: refaz a entrada; se continuar, a chave dá mais uma volta) e "Voltar ao login". A sessão e a conta lembrada são esquecidas |
| Perfil bloqueado (030, `403 account_suspended`) | Tela inteira `account_blocked`: "Seu perfil foi bloqueado", "Motivo: <motivo>." (texto puro, rola se for longo), "Se você acha que foi um engano, fale com a loja." e "Voltar ao login" |
| Pedido cancelado (017) | Tela inteira `order_cancelled` com "Pedido cancelado com sucesso.", "Ver pedido" e "Voltar ao cardápio" |

Regras dos textos: nenhum código HTTP nem texto técnico (FR-007); sobre o servidor, "não
responde" ou "indisponível", **nunca** "desligado" (FR-015).

## Prioridade e recuperação (FR-008 a FR-010, FR-014)

- Uma inter tela por vez. Ordem: **sem internet (70) > fora do ar (60) > sessão expirada (50) >
  resultado do pagamento (40) > não encontrado / indisponível / erro inesperado (30) > campo e
  aviso (20) > erro parcial (10)**. Um erro novo só substitui o atual se a prioridade for igual
  ou maior.
- "Tentar novamente" repete a última ação. **Deu certo**: a tela toca a recuperação, os dados
  entram por baixo e o café passa; a navegação (ex.: ir à Home depois do login) acontece quando o
  café cobre a tela. **Falhou com o mesmo erro**: animação de falha, mesma tela. **O erro
  mudou** (ex.: o servidor voltou e a sessão expirou): sai a tela antiga e vale o catálogo.
- Toques durante a animação ou durante uma espera são ignorados (toque duplo não repete a ação).
- O envio do pedido só repete por toque, com a **mesma** chave de idempotência; a chave muda
  quando o carrinho muda.
- Respostas que chegam depois de a ação ser substituída ou depois de sair da tela são
  descartadas.
- Atualizações parciais (categoria, busca, resumo, status) mostram o erro só naquela parte; só
  sem internet, fora do ar e sessão expirada saem dela.

## Sem internet × fora do ar (research B3, sem pacote)

- **Sem internet**: falha de resolução de nome ou rede inalcançável (`Failed host lookup`,
  `Network is unreachable`, errno 7/51/101/11001) ou, na web, `navigator.onLine == false`.
- **Fora do ar**: conexão recusada, tempo esgotado, `5xx`, `service_unavailable`.
- Na tela sem internet, o app consulta `GET /health` em **3 s, 6 s, 12 s e depois a cada 15 s**,
  cada espera com **±20 %** de variação; na web, consulta na hora quando o navegador avisa que a
  rede voltou (evento `online`); "Tentar novamente" consulta na hora e reinicia o intervalo.
- Quando a rede volta: **leituras** repetem sozinhas, os arcos do Wi-Fi voltam e o café passa até
  a tela que o cliente tentava abrir. O envio do pedido espera o toque. Se a rede voltou mas o
  servidor não responde, troca para a tela de fora do ar.
- **Limitação aceita**: Wi-Fi conectado sem internet de verdade pode aparecer como "fora do ar".
