# Simulações do Coffee Shop

O que é **simulado** no sistema, onde está e como remover (constitution, princípio VII). Toda
rota simulada aparece no contrato com `x-simulated: true` e "Simulado" no resumo.

## Operações de demonstração

**Quem chama (024, contrato 1.6.0):** todas as rotas `/demo/*` exigem a sessão de uma conta **ADM** e
ficam na aba **Demonstração** do Painel de ADM, menos `/demo/inbox` e `/demo/nfce` (o cliente abre) e
`/demo/reset` e `/demo/legal/{type}/publish` (aceitam a chave `X-Demo-Key` **ou** a sessão de ADM).
Cliente → `403 forbidden`. As operações num pedido agem como o dono do pedido (as notificações e os
efeitos são os mesmos) e cada uma vira uma linha `demo.<operação>` no registro de ações. A aba também
tem os botões "Forçar: <inter tela>", que mostram cada inter tela de erro da 004 no app do ADM, e só
aparece com `DEMO_MODE=true` (`GET /admin/demo`).

### `POST /v1/demo/orders/{id}/advance` — avançar o pedido

- **O que faz:** avança uma etapa do pedido escolhido na aba Demonstração (`placed → preparing →
  on_the_way → delivered`; na retirada, `preparing → delivered`). Em `delivered`, devolve o
  pedido igual. Desde a 024 o cliente não tem mais o botão "Atualizar status": o acompanhamento se
  atualiza sozinho a cada 5 s. Só funciona com
  `DEMO_MODE=true`; desligado → `403 demo_disabled`.
- **Por que existe:** não há loja nem entregador de verdade. Antes, o avanço acontecia
  escondido no `GET /orders/{id}`; agora a leitura nunca muda nada (spec 001, FR-007).
- **Onde está:**
  - contrato: `packages/api_contract/openapi.yaml` (`/demo/orders/{id}/advance`);
  - simulador dos testes: `MockApiClient._advance` e `MockDatabase.advanceOrder`
    (`packages/core/lib/src/api/`);
  - servidor: rota `demo` em `server/` (spec 002);
  - app: `AdminRepository.advance` e a cena `admin_demo`.
- **Como remover:** quando houver avanço real (painel da loja e do entregador, onda 7), apagar a
  rota do contrato (mudança MAJOR, ver `docs/API_CHANGELOG.md`), do simulador e do servidor, e
  o botão da aba Demonstração.

### `POST /v1/demo/reset` — restaurar os dados de demonstração

- **O que faz:** apaga pedidos, sessões e tentativas de login e volta ao seed (Ana, cardápio em
  R$, Palmas-TO). Resposta `204`.
- **Proteção:** só funciona com o servidor em `DEMO_MODE=true` **e** o cabeçalho `X-Demo-Key`
  igual à variável `DEMO_RESET_KEY`. Sem isso → `403 demo_disabled`, sem dizer se a chave estava
  errada. `DEMO_MODE` vem ligado (`true`), mas `DEMO_RESET_KEY` vem **vazia**: sem definir a
  chave, o reset pela API fica sempre `403`.
- **Onde está:**
  - contrato: `/demo/reset`;
  - simulador: `MockApiClient(demoMode: true, demoKey: ...)` e `MockDatabase.reset`;
  - servidor: rota `demo` e o comando `dart run bin/reset.dart` (spec 002, FR-004), que faz o
    mesmo pela linha de comando;
  - configuração: `DEMO_MODE` e `DEMO_RESET_KEY` em `server/.env` (exemplo em
    `server/.env.example`).
- **Como remover:** desligar `DEMO_MODE` (o servidor passa a responder sempre `403`) ou apagar a
  rota do contrato, do simulador e do servidor (MAJOR). O comando de linha de comando pode
  continuar para quem roda o servidor localmente.

## Dados de demonstração (seed base)

- **O que é:** o conteúdo que o servidor grava num banco vazio (`dart run bin/server.dart` ou
  `bin/migrate.dart`) e que o reset restaura (`server/lib/src/seed/seed_base.dart`; o simulador
  usa os mesmos dados em `MockDatabase`).
- **Conteúdo:** categorias Machiato, Latte e Americano; 7 cafés com preços em R$ (Iced Latte
  indisponível); a promoção "Leve 2, pague 1"; dois pedidos de histórico já entregues
  (`ord_1001` entrega e `ord_1002` retirada; na onda 3 entram também os `ord_0901` a `ord_0906`
  dos clientes de demonstração, ver abaixo) e o entregador Carlos Lima. A taxa de entrega é
  pela distância (008: R$ 5,00 até 3 km; ver "Mapa da entrega"). O próximo pedido é o `ord_1003`.
- **Contas** (todas já aceitaram os Termos e a Política 1.0):

  | Conta | Como entrar | Endereço |
  |---|---|---|
  | **Ana Souza** | `ana@coffee.dev` **ou** `ana`, senha `123456` | Plano Diretor Norte (o mesmo da onda 1) |
  | **Bia Google** | botão "Continuar com Google" (comprovante `demo-google`); sem senha | Taquaralto |
  | **Caio Apple** | botão "Continuar com Apple" (comprovante `demo-apple`); sem senha | Plano Diretor Sul |
  | **Davi Sem Endereço** | `davi@coffee.dev` ou `davi`, senha `123456` | nenhum: serve para ver o cadastro obrigatório do endereço (014-A) |

  As senhas são guardadas como hash bcrypt gerado na hora. A senha `123456` é **só da
  demonstração**: contas novas seguem a regra de 8 a 72 caracteres com letra e número.
- **Restaurar:** `dart run bin/reset.dart` (linha de comando, imprime o tempo gasto) ou
  `POST /v1/demo/reset` (acima). Os dois apagam numa transação pedidos, sessões, tentativas de
  login, chaves de idempotência e as tabelas da onda 2 (lembretes, limites por IP, recuperação,
  caixa de demonstração, fotos, aceites, endereços e cache de CEP), e reaplicam o seed. Os
  Termos voltam à versão 1.0.
- **Base criada na onda 1:** ao subir, o servidor confere se a base é do seed antigo e, se for,
  restaura uma vez o seed atual (`SeedBase.upgradeIfOutdated`). Sem isso, as contas antigas não
  teriam o aceite dos termos e ficariam presas no `403 terms_acceptance_required`.
- **Como remover:** trocar o seed por dados reais e tirar o `seedIfEmpty()` da subida em
  `server/bin/server.dart`.

## Contas e login (onda 2, spec 005)

### Confirmação de e-mail

- **O que faz:** no cadastro, o servidor confere só o formato do e-mail e dá a conta como
  confirmada na hora (`"emailConfirmation": "auto_approved"`, `users.email_confirmed_at`
  preenchido). O app mostra as etapas "Confirmando e-mail" e "E-mail confirmado".
- **Onde está:** `server/lib/src/auth/email_confirmer.dart` (`EmailConfirmer`, implementação
  `AutoApproveConfirmer`); o mesmo comportamento no simulador
  (`packages/core/lib/src/api/mock_api_client.dart`).
- **Como trocar pelo real:** escrever outro `EmailConfirmer` que envie um link ou código e só
  preencha `email_confirmed_at` quando o cliente confirmar, e passá-lo ao `AuthRoutes`. O contrato
  já tem `User.emailConfirmed`; o app não muda.
- **Reautenticação de conta Google/Apple (021-B):** "Baixar meus dados" manda `grant` (a autorização
  simulada do provedor, como no login da 005) no lugar da senha; para excluir, a conta sem senha digita
  "EXCLUIR". Com um provedor real, o `grant` seria o comprovante de um novo login no Google/Apple.
- **Troca de e-mail pelo perfil (010):** `PUT /me/email` usa o mesmo `EmailConfirmer` (`ProfileRoutes`):
  o e-mail novo vale na hora. Com um confirmador real, o e-mail novo ficaria pendente até a
  confirmação (`emailConfirmed: false`).

### Entrar com Google ou Apple

- **O que faz:** os botões "Continuar com Google" e "Continuar com Apple" abrem uma folha que
  simula a autorização. Ao autorizar, o app manda ao servidor um comprovante fixo (`demo-google`
  ou `demo-apple`) em `POST /v1/auth/external`, e o servidor entra na conta da Bia Google ou do
  Caio Apple. Qualquer outro comprovante → `401 invalid_grant`. Uma identidade nova criaria a
  conta sem senha e sem aceite (o app pede o aceite no primeiro acesso).
- **Onde está:** `server/lib/src/auth/external_identity.dart` (`ExternalIdentityProvider`,
  `SimulatedProvider` e o lugar reservado `RealProviderPlaceholder`); escolha pela variável
  `EXTERNAL_AUTH` (`simulated`, padrão, ou `real`); a folha simulada fica em `lib/scenes/login/`.
- **Como trocar pelo real:** implementar o provedor real (conferir o ID token do Google e o token
  da Apple), ligá-lo com `EXTERNAL_AUTH=real` e trocar a folha simulada pelo SDK de cada
  provedor no app. A rota, o `AuthResult` e as telas continuam iguais.

### Carteiro e caixa de demonstração (recuperação de senha)

- **O que faz:** em "Esqueci minha senha", o servidor gera um código de 6 dígitos (15 min, uso
  único, 5 tentativas, novo pedido só depois de 60 s) e, em vez de mandar e-mail, grava a
  mensagem numa **caixa de demonstração** e mostra o código no terminal do servidor. O app
  mostra o aviso "Caixa de demonstração", que lê a caixa por `GET /v1/demo/inbox?to=<conta>` (as
  5 mensagens mais recentes). Nenhuma outra rota devolve o código.
- **Proteção:** a caixa só responde com `DEMO_MODE=true`; desligado → `403 demo_disabled`, e o
  app esconde o aviso.
- **Onde está:** `server/lib/src/auth/mailer.dart` (`Mailer`, `DemoInboxMailer` e o esqueleto
  `SmtpMailer`), escolha pela variável `MAILER` (`demo`, padrão, ou `smtp`); a rota da caixa em
  `server/lib/src/demo/demo_routes.dart`; o aviso em `lib/scenes/password_recovery/`.
- **Como trocar pelo real:** completar o `SmtpMailer` (ou outro serviço de e-mail) e usar
  `MAILER=smtp`; com ele, nada é gravado na caixa. Depois, apagar a rota `/demo/inbox` do
  contrato, do simulador e do servidor (MAJOR) e o aviso do app.

## Termos, privacidade e créditos (onda 2, spec 021-A)

### Textos de demonstração

- **O que é:** os Termos de Uso, a Política de Privacidade e os Créditos 1.0 são textos de um
  **projeto de estudo**, escritos para a demonstração. **Não são aconselhamento jurídico** nem
  foram revisados por advogado. Um app de verdade precisa de textos próprios, revisados.
- **Onde está:** `server/lib/src/legal/legal_texts.dart` (gravados no seed); o app só exibe o que
  vem de `GET /v1/legal/{type}`.

### Publicar uma versão nova (`POST /v1/demo/legal/{type}/publish`)

- **O que faz:** publica uma versão nova (versão atual + 0.1) dos Termos, da Política ou dos
  Créditos, com um resumo das mudanças (`changesSummary`, até 500 caracteres). Depois disso, quem
  não aceitou a versão nova recebe `403 terms_acceptance_required` nas rotas com login, e o app
  abre a tela "Atualizamos nossos termos".
- **Proteção:** como o reset, só com `DEMO_MODE=true` **e** o cabeçalho `X-Demo-Key` igual a
  `DEMO_RESET_KEY`; senão `403 demo_disabled`.
- **Como testar:** definir `DEMO_RESET_KEY` em `server/.env` e chamar, por exemplo,
  `curl -X POST http://localhost:8080/v1/demo/legal/terms/publish -H "X-Demo-Key: <chave>"
  -H "Content-Type: application/json" -d "{\"changesSummary\": \"Texto de teste\"}"`. O reset
  volta tudo à 1.0.
- **Como remover:** quando houver painel de ADM (onda 7), a publicação passa para ele; apagar a
  rota do contrato, do simulador e do servidor (MAJOR).

## Endereço (onda 2, spec 014-A)

### Consulta de CEP (ViaCEP) e plano B

- **O que faz:** o servidor consulta o CEP no **ViaCEP**
  (`https://viacep.com.br/ws/{cep}/json/`, gratuito, sem chave), nunca o app. O CEP só entra na
  URL depois de virar 8 dígitos. Cada consulta fica guardada por 30 dias (tabela `cep_lookups`):
  a segunda consulta do mesmo CEP volta com `source: "cache"` sem chamar o ViaCEP. O limite é de
  30 consultas por minuto por conta.
- **Política de uso do ViaCEP:** é um serviço público e gratuito, que pede uso moderado; o cache e
  o limite por conta existem para não sobrecarregá-lo.
- **Plano B:** se o ViaCEP não responder em **5 s**, o servidor aceita o CEP pela **faixa de CEPs
  de Palmas** (77000-000 a 77299-999) e devolve `source: "fallback"` sem rua e setor; o app avisa
  e deixa o cliente digitar. O serviço fora do ar nunca vira a tela de fora do ar. O plano B não
  vai para o cache.
- **Área de entrega:** só o município de Palmas-TO (Taquaralto incluso). CEP de outra cidade →
  `422 outside_service_area`.
- **Onde está:** `server/lib/src/address/cep_provider.dart` (`CepProvider`, `ViaCepProvider` e
  `SimulatedCepProvider`, com uma base de CEPs conferidos no ViaCEP em 2026-12-02);
  `server/lib/src/address/address_routes.dart`; escolha pela variável `CEP_PROVIDER` (`viacep`,
  padrão, ou `simulated` para demonstrar sem internet).
- **Como trocar de serviço:** escrever outro `CepProvider` (ex.: BrasilAPI,
  `https://brasilapi.com.br/api/cep/v1/{cep}`) que devolva cidade, estado, rua e setor, e
  escolhê-lo no `CEP_PROVIDER`. O contrato e o app não mudam.

## Catálogo da onda 3 (specs 006 e 031)

### Avaliações e clientes de demonstração

- **O que é:** as notas dos cafés agora são **calculadas** das avaliações (média com 1 casa e o
  total). Para haver o que mostrar, o seed traz **5 clientes de demonstração** (Carla M., e outros
  quatro, `u_r1` a `u_r5`) que **não entram no app** (a senha guardada não é um hash válido), com
  pedidos de retirada já entregues (`ord_0901` a `ord_0906`) e **19 avaliações**. O Iced Latte fica
  sem avaliações, para mostrar "Ainda sem avaliações".
- **Por quê:** avaliar é da spec 019 (onda 5); até lá a seção dos detalhes é só leitura.
- **Como remover:** tirar `_reviewers`, `_reviewerOrders` e `_reviews` de
  `server/lib/src/seed/seed_base.dart` (e o espelho em `packages/core/lib/src/api/mock_catalog.dart`).

### Indicação do dia (`GET /me/recommendation`)

- **Regra** (função pura `Recommender.pick`, `server/lib/src/catalog/recommender.dart`; o
  simulador tem a mesma em `MockRecommender`):
  1. sem pedidos, o café disponível **mais pedido da loja** (empate: ordem do cardápio);
  2. com pedidos, para cada café pedido (do mais recente, últimos 5 pedidos), um café disponível
     da **mesma categoria** e depois do **mesmo grão** que a conta ainda não pediu;
  3. se todos os relacionados já foram pedidos, o relacionado mais pedido;
  4. nenhum café disponível: `204` (o app não mostra nada).
- Com o seed: **Ana** recebe o Caffe Panna (mesma categoria do Americano que ela pediu); **Davi**
  recebe o Caffe Mocha (o mais pedido).
- **Sorteio:** a resposta traz `chance`, lida de `RECOMMENDATION_CHANCE` (padrão `0.25`). O app
  sorteia uma vez por abertura, depois que a Home carrega sem erro. Para ver o popup sempre, suba o
  servidor com `RECOMMENDATION_CHANCE=1`; para nunca, `0`.
- **Como remover:** tirar a chamada `_drawRecommendation()` da `HomeViewModel`; a rota pode ficar.

### Mais pedidos (`GET /catalog/popular`)

Até 5 cafés disponíveis, ordenados pela soma das quantidades de todos os pedidos da loja (com o
seed: Caffe Mocha, Americano, Flat White, Mocha Fusi, Caffe Panna). Aparece na busca com o campo
vazio.

### Histórico de buscas

As últimas 5 buscas ficam **só no aparelho** (cofre do sistema pelo `flutter_secure_storage`, chave
`coffee.search_history`; na web e com o simulador, em memória) e são apagadas no logout. Nunca vão
ao servidor.

## Pagamento (007)

O servidor não fala com banco nenhum: ele usa o **banco simulado** `SimulatedPaymentGateway`
(`server/lib/src/payments/payment_gateway.dart`). Nada é cobrado de verdade e o código de
segurança (CVV) nunca é gravado nem registrado em log.

### Cenários por produto

A decisão é pura (`PaymentScenario.decide`, `server/lib/src/payments/payment_scenario.dart`),
pela marca `products.payment_scenario` dos cafés do carrinho, nesta ordem:

| Ordem | Se o carrinho tem… | Resultado | Produtos do seed |
|---|---|---|---|
| 1 | algum "sempre recusa" | **recusado** ("Pagamento recusado pelo banco. Tente outra forma de pagamento.") | Mocha Fusi |
| 2 | algum "sempre estorna" | aprovado pelo banco e **estornado** (o pedido não pôde ser confirmado) | Caffe Panna |
| 3 | só "sempre aprova" | **aprovado** | Caffe Mocha, Americano |
| 4 | qualquer café comum | **sorteio**: aprova com chance `PAYMENT_APPROVAL_RATE` (padrão `0.8`) | os demais |

O simulador em memória dos testes (`MockCart`) usa as mesmas marcas, mas o sorteio dos comuns
aprova sempre (`approvalRate = 1.0`), para os testes não variarem.

### Tempo e estorno

- O banco responde depois de uma espera sorteada em `PAYMENT_DELAY_MS` (padrão `1000-3000`; um
  número só fixa a espera; `0` nos testes).
- Tempo limite `PAYMENT_TIMEOUT_MS` (padrão `15000`): sem resposta, o servidor pede o estorno e o
  pedido fica `not_paid` com "O banco não respondeu a tempo. O valor foi estornado."
- O app espera até **20 s** só no envio com cartão e, se estourar, repete o envio uma vez com a
  **mesma chave** (devolve o pedido no estado atual).
- Todo estorno fica registrado na tabela `refunds` (`confirmation_failed` ou `timeout`).

### Variáveis

| Variável | Padrão | Para quê |
|---|---|---|
| `PAYMENT_SIMULATION` | `scenarios` | `random` ignora as marcas e sorteia tudo |
| `PAYMENT_APPROVAL_RATE` | `0.8` | chance de aprovar um café comum (0 a 1) |
| `PAYMENT_DELAY_MS` | `1000-3000` | espera do banco (faixa ou número, 0 a 10000) |
| `PAYMENT_TIMEOUT_MS` | `15000` | tempo limite do banco (1000 a 60000) |

### Cartão de demonstração

A Ana tem o **Visa final 4242** ("ANA SOUZA", validade 12/30). Qualquer código de 3 ou 4 dígitos
serve.

### Cadastro de cartão (011-A)

"Adicionar cartão" no pagamento cadastra um cartão **só de demonstração**: o servidor confere o
formato (13 a 19 dígitos, dígito verificador de Luhn, validade não vencida, código de 3 ou 4
dígitos), **sem confirmar com banco nenhum**, e grava só bandeira, 4 últimos, nome e validade. O
número completo e o código nunca são gravados nem registrados (`SimulatedCardVault`). Até 5 por
conta; o mesmo cartão (bandeira, 4 últimos e validade) não entra duas vezes.

Números de teste (qualquer nome, validade futura e código):

| Número | Bandeira |
|---|---|
| `4242 4242 4242 4242` | Visa |
| `5555 5555 5555 4444` | Mastercard |
| `6362 9700 0045 7013` | Elo |
| `3782 822463 10005` | Cartão (outra) |
| `4242 4242 4242 4241` | recusado (Luhn) |

Prefixos Elo reconhecidos (lista curta, só para a demonstração; `CardBrand` no servidor e
`CardFormat` no app): `636368`, `636297`, `504175`, `438935`, `451416`, `457631`, `457632` e as
faixas `506699`–`506778`, `509000`–`509999`, `650031`–`650033`. Fora deles: Visa começa com 4,
Mastercard com 51 a 55 ou 2221 a 2720.

**Como trocar por um cofre real**: implemente `CardVault` (`server/lib/src/payments/card_vault.dart`)
com a tokenização do adquirente e guarde o token devolvido junto do cartão mascarado; em produção o
número deve ir do app direto ao adquirente (o servidor nunca o vê).

### Como trocar por um banco real

Escreva uma classe que implemente `PaymentGateway` (`charge` e `refund`) e passe-a ao
`AppContext` (`paymentGateway:` em `createContext`). As rotas não mudam. Depois, apague as marcas
`payment_scenario` dos produtos (ou ignore-as com `PAYMENT_SIMULATION=random`).

### Bloco de confirmação do gateway

**O que é simulado.** O resultado do cartão (crédito e débito) e do Pix vem de um bloco que imita a
resposta de um gateway real (`server/lib/src/payments/gateway_confirmation.dart`,
`GatewayConfirmation`). Ele recebe `reference`, `amountCents` e `method` e devolve aprovado ou
recusado. Não há chamada de rede: o bloco só sorteia, aprovando com a chance de
`PAYMENT_APPROVAL_RATE` (padrão 0,8). O endereço do gateway real que ele cita
(`https://gateway-de-pagamento.exemplo/v1/confirmations`) é fictício. Os cafés de cenário (acima)
são decididos antes do bloco.

**Como trocar pelo real.** Troque só o corpo de `GatewayConfirmation.respond` pela chamada HTTP ao
gateway escolhido. As rotas e o formato das respostas não mudam. Detalhes no contrato:
[docs/API.md, "Bloco de confirmação do gateway de pagamento"](API.md#bloco-de-confirma%C3%A7%C3%A3o-do-gateway-de-pagamento-simulado).

## Pix (015)

O Pix também é **simulado**: nenhum valor é cobrado e o código não pode ser pago em banco
nenhum.

- **Código "copia e cola"**: BR Code (EMV) montado por `BrCode.build`
  (`server/lib/src/payments/br_code.dart`), com o recebedor "COFFEE SHOP DEMONSTRACAO",
  Palmas, o valor do pedido, um identificador novo a cada cobrança e o CRC16. A **chave** é
  `pix@coffeeshop.invalid`: o domínio `.invalid` é reservado (RFC 2606) e nunca existe, então
  nenhum banco aceita o código. A tela mostra a etiqueta "Demonstração".
- **QR Code**: gerado no servidor pelo pacote `qr` **do mesmo texto** do código (o app só
  desenha a matriz). No simulador em memória dos testes, a matriz é só de forma (não é legível).
- **Resposta do banco**: sorteada na criação, pelos mesmos cenários do pagamento (Caffe Mocha e
  Americano pagam, Mocha Fusi é negado, Caffe Panna é estornado, os demais pagam com
  `PAYMENT_APPROVAL_RATE`), e aplicada entre 5 e 15 s depois (`PIX_SETTLE_SECONDS`) pelo
  `PixSettler`, uma tarefa do servidor que roda a cada segundo. A consulta (`GET`) só lê.
- **Prazo**: 10 minutos (`PIX_EXPIRY_SECONDS`). Vencido, o Pix fica "expirado" e o resultado
  oferece "Gerar novo Pix" (código e prazo novos, mesmo pedido) ou "Voltar ao carrinho".
- **"Responder o Pix agora"** (`POST /demo/orders/{id}/pix/settle`, só com `DEMO_MODE=true` e
  sessão de ADM): o banco responde já, com o resultado sorteado. Desde a 024 o botão fica na aba
  Demonstração do ADM; a tela do Pix do cliente só mantém a etiqueta "Demonstração".

| Variável | Padrão | Para quê |
|---|---|---|
| `PIX_EXPIRY_SECONDS` | `600` | prazo do Pix (1 a 3600 s); use `30` para ver a expiração |
| `PIX_SETTLE_SECONDS` | `5-15` | quando o banco simulado responde (faixa ou número, 0 a 600 s) |

### Como trocar por um Pix real

Implemente `PixGateway` (`server/lib/src/payments/pix_gateway.dart`) com o provedor escolhido:
o código e o QR vêm dele, e o aviso de pagamento chega por webhook (troque o `PixSettler` pela
rota do webhook, que aplica o mesmo `PixService.settle`). Passe a classe ao `AppContext`
(`pixGateway:`) e desligue o atalho com `DEMO_MODE=false`. As rotas e o app não mudam.

## Cupons (022-A)

Cupons de demonstração, um por caso (seed do servidor e simulador do `core`), com datas relativas
ao momento do seed:

| Código | Regra | Caso |
|---|---|---|
| `CAFE10` | 10% nos produtos, em pedidos a partir de R$ 20,00 | percentual com mínimo |
| `MENOS5` | R$ 5,00 de desconto nos produtos | valor fixo |
| `LEVE2` | 50% no Caffe Mocha e no Flat White (promoção "Leve 2, pague 1", banner) | cafés específicos |
| `VENCIDO` | 15%, terminou ontem | expirado |
| `EMBREVE` | 15%, começa daqui a 7 dias | ainda não começou |
| `BEMVINDO10` | 10% no primeiro pedido, 30 dias, só da conta | boas-vindas (Bia, Caio, Davi e toda conta nova) |

Promoções ativas: "Leve 2, pague 1" (`LEVE2`, banner) e "10% para o seu café" (`CAFE10`). Toda
conta nova recebe o `BEMVINDO10` (30 dias, só para o primeiro pedido pago).

**Como trocar por cupons reais**: os cupons são dados (tabelas `coupons`, `coupon_products` e
`promotions`, migração `010_coupons`); basta apagá-los do seed e cadastrar os reais pelo Painel
de ADM (Promoções e cupons, 025).

## Mapa da entrega (008)

- **Serviços (gratuitos, sem chave):** trajeto pelo **OSRM** (`router.project-osrm.org`), ponto do
  endereço pelo **Nominatim** e imagens do **OpenStreetMap** (`tile.openstreetmap.org`). Só o
  servidor chama o trajeto e o ponto; o app só baixa as imagens do `tileUrl`.
- **Atribuição:** "© colaboradores do OpenStreetMap", sempre visível no mapa real (também em
  [Créditos](../README.md#créditos)).
- **Limites respeitados:** `User-Agent` próprio (`CoffeeShopDemo/1.4`, com `MAP_CONTACT` se
  houver), 1 pedido por segundo no Nominatim, 5 s de espera (`MAP_TIMEOUT_MS`) e cache de 30
  dias (`MAP_CACHE_DAYS`, tabelas `map_routes` e `map_geocodes`, migração `011_map`).
- **Área:** só Palmas-TO (polígono do município em `server/lib/src/map/palmas_area.dart`); uma
  resposta fora da área é tratada como serviço fora.
- **Pontos de demonstração** (conferidos no OpenStreetMap em 2026-12-03):

  | Ponto | Latitude, longitude |
  |---|---|
  | Loja (Praça dos Girassóis) | -10.1845, -48.3336 |
  | Ana (104 Norte, CEP 77006-002) | -10.1789, -48.3276 |
  | Bia (Taquaralto, CEP 77064-540) | -10.3345, -48.2926 |
  | Caio (ACSU SO 20, CEP 77015-202) | -10.1948, -48.3360 (aproximado pela 202 Sul) |

- **Plano B (`source: fallback`):** com o serviço fora, lento ou com `MAP_PROVIDER=simulated`, o
  servidor devolve um trajeto aproximado em "L" (distância em linha reta × 1,3, 7 m/s) e
  `tileUrl: null`; o app mostra o **mapa simplificado** (`SimpleMap` do Design System) com o
  aviso e "Tentar de novo". Se as imagens não chegarem em 5 s, o app faz o mesmo. O plano B não
  entra no cache, então o mapa real volta sozinho. Nunca vira tela de "fora do ar".
- **Entregador (Simulado):** a posição sai do tempo desde "Saiu para entrega" sobre o trajeto
  (até 95%), não de um GPS. O GPS real chega com o painel do entregador (028, onda 7).
- **Taxa pela distância:** R$ 5,00 até 3 km, + R$ 1,00 por km ou fração, teto R$ 15,00 (tabela
  `settings`: `delivery_fee_base`, `delivery_fee_base_km`, `delivery_fee_per_km`,
  `delivery_fee_max`). O cálculo usa o trajeto guardado ou o aproximado, nunca a rede, por isso
  carrinho e pedido mostram sempre o mesmo valor.
- **Ponto do endereço (014-B):** depois do formulário, o cadastro abre o mapa com o pino no
  ponto provável (Nominatim; não achado = centro do setor). O cliente arrasta o mapa sob o pino e
  vê a distância e a taxa; "Confirmar endereço" grava o ponto (`confirmed`). Com o mapa fora, o
  endereço é salvo com o ponto pendente e o pedido mostra "Confirme o ponto no mapa". Até lá, a
  taxa usa o ponto aproximado do CEP ou do setor.
- **Simulador (`MockApiClient`):** sempre o plano B, com a mesma geometria e a mesma taxa.
- **Como trocar de serviço:** implemente `MapProvider` (`server/lib/src/map/map_provider.dart`)
  e escolha por `MAP_PROVIDER`; as URLs ficam em `MAP_ROUTE_URL`, `MAP_GEOCODE_URL` e
  `MAP_TILE_URL` (vazio = sem imagens, sempre o mapa simplificado). Para um volume real de
  uso, troque os servidores públicos por um próprio ou pago (as regras de uso do OSRM e do
  OpenStreetMap pedem isso).

## Encerramento da entrega (016)

Enquanto o Painel do entregador (028) e a tela do ADM (025) não existem, as marcações do
entregador e a decisão da análise são **operações de demonstração** (`DEMO_MODE=true`):

- `POST /demo/orders/{id}/courier` com `mark`: `delivered` ("Cliente recebeu"), `absent`
  ("Cliente ausente", volta a `at_door` com o aviso de nova tentativa) ou `refused` (cancela
  com o reembolso em `processing` e o cupom de volta).
- `POST /demo/orders/{id}/review` com `decision`: `retry` (volta a "Saiu para entrega"),
  `cancel`, `cancel_full_refund` (devolve tudo, inclusive a entrega) ou `close` (conclui).
- `POST /demo/deliveries/sweep` com `now` opcional: aplica os prazos como se fosse aquele
  instante. O servidor também varre sozinho a cada `DELIVERY_SWEEP_SECONDS` (30) e aplica os
  prazos em toda leitura do pedido; o prazo é `DELIVERY_CONFIRM_TIMEOUT_MIN` (60).
- A fila de análise (`delivery_reviews`) e a marcação do entregador são internas: nunca saem no
  JSON do cliente.

### Como trocar pelo real

- A 028 grava as mesmas marcações pela conta do entregador (as rotas `/demo/.../courier` saem).
- A 025 já lê a fila `delivery_reviews` e decide pela tela do ADM (Revisões, `POST
  /admin/reviews/{orderId}/decision`, com nota). A rota `/demo/.../review` continua na aba
  Demonstração só para os testes.
- O simulador do app (`packages/core/lib/src/api/mock_delivery.dart`) segue as mesmas regras.

## Painel do entregador: GPS real e plano B (028)

- **Real**: no celular (Android/iOS) o painel usa o GPS do aparelho pelo pacote `geolocator`, com a
  permissão explicada antes ("Usamos sua localização só durante as entregas…"), e manda a posição a
  cada 10 s só com entrega na rua. "Abrir no app de navegação" usa o `url_launcher` com o link do
  Google Maps (abre o app instalado ou o site).
- **Plano B (simulado)**: no **navegador** o painel não pede a localização e mostra o selo
  "Posição simulada". Com a localização negada no celular, também nada é enviado. Nos dois casos,
  o mapa do cliente usa a posição pelo trajeto da 008 (`courier.source: simulated`). Ponto real com
  mais de 30 s também volta para a simulada.
- O servidor ignora pontos fora do retângulo de Palmas ou "pulando" (mais de 150 km/h desde o anterior)
  e apaga o trajeto 24 h depois de a entrega terminar.
- **Sem internet**: as marcações ficam numa fila no aparelho (`lib/app/pending_marks.dart`) com um id
  único e a hora do toque; vão quando a rede volta, e o servidor aceita cada id uma vez. A fila fica em
  memória enquanto o app está aberto.
- A operação de demonstração `POST /demo/orders/{id}/courier` continua na aba Demonstração do ADM para
  testar sem a conta do entregador.
- O mapa da entrega no painel é o simplificado do Design System (loja, destino e a posição do GPS).
- O simulador do app (`packages/core/lib/src/api/mock_courier.dart`) segue as mesmas regras.

## Cancelamento e reembolso (017)

- O banco simulado confirma o cancelamento depois de `PAYMENT_DELAY_MS` (o mínimo da faixa):
  o `CancellationSettler` passa o reembolso de `processing` para `available` a cada segundo. Para
  não esperar, `POST /demo/orders/{id}/cancellation/settle` (**Simulado**).
- "Solicitar reembolso" chama o `PaymentGateway.refund` com o valor parcial; o banco simulado
  sempre aceita. Nada é devolvido de verdade (cartão ou Pix).
- A taxa de cancelamento fica em `settings.cancellation_fee_percent` (10) e o ADM a muda na tela
  Taxas (025), junto com a taxa de entrega pela distância; cada pedido guarda a sua no momento da
  compra. O simulador do app (`mock_admin_operation.dart`) usa os mesmos valores no carrinho, na
  cotação e na política de cancelamento.
- Como trocar: implemente `PaymentGateway.refund` com o banco real e troque o
  `CancellationSettler` pela resposta (webhook) do banco.

## Comprovante e NFC-e simulada (018)

**O que é simulado.** Ao aprovar o pagamento (cartão ou Pix), o servidor emite uma **NFC-e de
demonstração (modelo 65)** a partir de um modelo, **sem consultar a SEFAZ**. O comprovante (PDF),
o DANFE NFC-e (PDF, cupom de 80 mm) e o XML são gerados pelo servidor; o app só os salva ou
compartilha (`share_plus` no celular, link de download na web).

- **Emitente fictício** (`settings` do seed, `fiscal_*`): "Coffee Shop Demonstração Ltda",
  CNPJ `99.999.999/0001-91` (dígitos de verificação corretos, sem empresa real), IE
  `ISENTO-DEMONSTRAÇÃO`, endereço da loja na Praça dos Girassóis.
- **Chave de acesso** de 44 dígitos (UF 17, AAMM, CNPJ, modelo 65, série, número, tipo de
  emissão, código numérico e DV módulo 11) e **protocolo de autorização simulado**.
- O **QR Code** aponta para `GET /v1/demo/nfce?chave=…`, uma página "Documento de demonstração,
  sem valor fiscal" — nunca para a SEFAZ.
- Todo arquivo traz **"SEM VALOR FISCAL — DOCUMENTO DE DEMONSTRAÇÃO"**; o XML marca
  `<tpAmb>2</tpAmb>` (homologação), sem DTD nem entidades externas. Textos do cliente são
  escapados (`xml_text.dart`).
- Uma nota por pedido (idempotente). Se a emissão falhar, o pedido segue e a nota fica "Em
  processamento"; o `InvoiceRetrier` tenta de novo a cada `FISCAL_RETRY_SECONDS` (30). Cancelar
  ou estornar o pedido cancela a nota (evento simulado) e os PDFs ganham a tarja "CANCELADA".
- **PDF sem pacote**: o pacote `pdf` aprovado no plano não instala junto do `qr ^4` do Pix (exigiria
  rebaixar a biblioteca do QR). O servidor usa um gerador pequeno próprio
  (`server/lib/src/fiscal/simple_pdf.dart`, PDF 1.4 com fontes padrão e o QR desenhado em
  retângulos). Trocar pelo `pdf` mais tarde só muda `pdf_documents.dart`.

**Variáveis.** `FISCAL_ISSUER=simulated` (única opção hoje) e `FISCAL_RETRY_SECONDS=30`.

**O que a emissão real exige.** Certificado digital A1 do contribuinte, credenciamento como
emissor de NFC-e na SEFAZ-TO, o código de segurança do contribuinte (CSC) para o QR Code, o
leiaute oficial completo (com assinatura XML) e um plano de contingência (emissão off-line).

**Como trocar.** Implemente `FiscalIssuer` (`server/lib/src/fiscal/fiscal_issuer.dart`) com a
emissão real, aceite o novo valor em `FISCAL_ISSUER` (`config.dart`) e escolha a implementação em
`app_context.dart`. Troque o emitente do seed pelos dados reais e o QR pela URL de consulta da
SEFAZ. O app e o contrato não mudam. Para remover a nota, retire o `InvoiceService` das
aprovações e as rotas `/invoice*`; o comprovante continua.

## Notificações (020)

As notificações são **reais** no servidor (tabela `notifications`, criadas na mesma transação de
cada evento). O que é simulado são os **eventos**: na onda 5 eles vêm das operações de
demonstração da 016 e da 017 (avançar, entregador, decisão da análise, banco do cancelamento) e do
banco simulado do pagamento. Na onda 7 (028, 025, 029) os mesmos eventos virão do Painel do
entregador e da tela do ADM, sem mudar o contrato.

- **Aviso do Pix**: o `PixSettler` cria "Seu Pix expira em 2 minutos" quando faltam 2 minutos e o
  Pix continua pendente (uma vez por cobrança). Para testar sem esperar:
  `POST /v1/demo/pix/{orderId}/expiring` (só com `DEMO_MODE=true`).
- **No app**: o contador é buscado a cada 5 s com o app aberto (`NotificationPoller`); não há
  push. Trocar por push (FCM ou Web Push) exige só outra forma de acordar o app: a lista e o
  contrato continuam.
- O simulador em memória do `core` (`MockNotifications`) cria as mesmas notificações nos mesmos
  eventos; a bateria de contrato roda nos dois.

## Outras simulações

- **Conta ADM de demonstração** (024): `admin` / `admin@coffee.dev` / `123456`, papel `adm`, no seed
  (`SeedBase.adminId`). Entra só com senha e nunca é lembrada. Para remover: apagar a conta do seed
  e criar o ADM real pela tela de Usuários (026).
- **Pedidos de hoje no seed** (024): `ord_0951` a `ord_0953`, de contas de avaliadores que não
  entram, para o início do painel não abrir zerado. Para remover: apagar de `seed_base.dart` e do
  `MockDatabase._seedOrders`.

- **Contas em análise e bloqueada** (030): `cliente_analise` (em análise) e `cliente_bloqueado`
  (motivo "Uso indevido de cupons"), senha `123456`, no seed (`SeedBase.reviewEmail`,
  `SeedBase.blockedEmail`) e no `MockDatabase`. Para remover: apagar as duas contas do seed.

## Esteira de testes (009, onda 9)

A esteira (`tool/esteira.ps1` no Windows, `tool/esteira.sh` no Linux, macOS e GitHub Actions) sobe
um **servidor de teste só dela**, num banco próprio, com os sorteios fixos (research R3, FR-004).
Essas variáveis valem só para o processo desse servidor; o `server/.env` não é lido nem alterado
pelo script (research R6).

| Variável | Valor na esteira | Por quê |
|---|---|---|
| `DATABASE_NAME` | `coffee_esteira` | banco próprio, criado e migrado pelo `bin/migrate.dart --criar`; o `coffee_shop` não é tocado |
| `PORT` | uma porta livre | não briga com o servidor de desenvolvimento |
| `DEMO_MODE` | `true` | os fluxos usam a aba Demonstração (avançar pedido, pagar o Pix…) |
| `DEMO_RESET_KEY` | aleatória, nova a cada rodada | o reset antes de cada fluxo (FR-003); nunca vem do `.env` |
| `RECOMMENDATION_CHANCE` | `0` | o popup da indicação do dia não aparece sozinho |
| `PAYMENT_SIMULATION` | `scenarios` | os cafés de cenário decidem: Caffe Mocha aprova, Mocha Fusi recusa, Caffe Panna estorna |
| `PAYMENT_DELAY_MS` | `0` | o banco simulado responde na hora |
| `PIX_SETTLE_SECONDS` | `600` | o Pix só é pago pelo atalho do ADM (o fluxo decide quando) |
| `PIX_EXPIRY_SECONDS` | `8` | o fluxo "Pix expirado" vê o prazo vencer em segundos |
| `MAP_PROVIDER`, `CEP_PROVIDER` | `simulated` | sem serviço de fora (decisão A-2); o real só na etapa `servico-real`, à mão |
| `BCRYPT_COST` | `4` | login rápido nos testes (no uso normal fica o custo do `.env`) |
| `DELIVERY_SWEEP_SECONDS` | `3600` | a varredura dos prazos só roda quando o teste chama `/demo/deliveries/sweep` |

Os prazos longos (1 h na porta, 24 h do GPS, 6 meses do chat, 90 dias dos cupons) são testados
**recuando as datas no banco de teste** (decisão A-1), sem relógio de teste no servidor.

**Para remover**: a esteira não muda o comportamento do app nem do servidor; basta apagar
`tool/esteira*`, `test/e2e/` e `.github/workflows/esteira.yml`.

As demais simulações entram aqui nas ondas em que forem implementadas.
