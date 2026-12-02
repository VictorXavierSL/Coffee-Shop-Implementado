# Research — 001 Contrato da API (parte BASE, onda 1)

Escopo: só a **base** da 001 (convenções, formato de erro, autenticação das rotas, versão do
contrato) e o que a **002 base** precisa do contrato (saúde do servidor, operação explícita de
demonstração, restauração). As rotas das ondas 2–8 entram depois, em fatias (`specs/ONDAS.md`,
regra 2).

Decisões tomadas pelo dono do repositório nesta sessão (2026-12-02):

- Docker **não** é obrigatório: Postgres local (instalado ou portátil, sem administrador);
  Docker Compose só como sugestão no README → constitution **1.7.1**.
- Dinheiro no JSON: **número em reais com 2 casas** (ex.: `14.90`); o servidor calcula em
  centavos inteiros.
- App: pacote oficial **`http`** do Dart no `HttpApiClient` → exceção no princípio X (1.7.1).

---

## R1. Formato legível por máquina

- **Decision**: OpenAPI **3.0.3** em YAML, num pacote Dart puro `packages/api_contract/`
  (`openapi.yaml` + validador usado pelos testes). `docs/API.md` continua como referência
  legível (FR-002) e o README ganha o resumo (FR-001).
- **Rationale**: padrão de mercado pedido na FR-003; o 3.0.3 é o mais suportado por
  visualizadores (Swagger UI, Redoc) e tem `nullable`, que mapeia bem os campos `null` atuais.
- **Alternatives**: OpenAPI 3.1 (JSON Schema completo, mas ferramentas menos estáveis); JSON
  Schema solto (sem rotas); só Markdown (não verificável — FR-009).

## R2. Verificação automática do contrato (FR-009)

- **Decision**: um validador pequeno em `packages/api_contract` (Dart puro, sem Flutter) lê o
  `openapi.yaml` com o pacote `yaml` e confere cada resposta: código HTTP previsto para a rota,
  campos obrigatórios, tipos, `enum`, `nullable`, formato `date-time` e o envelope de erro.
  - `packages/core/test/contract/`: a **mesma bateria** roda contra o `MockApiClient` sempre, e
    contra o servidor real (via `HttpApiClient`) quando a variável `CONTRACT_BASE_URL` existe;
    sem ela, esse grupo é pulado (testes do app continuam sem servidor — 002 US4).
  - `server/test/contract/`: a bateria roda contra o handler do servidor em processo.
  - Falha mostra **rota, campo e diferença** (US2, cenário 3).
- **Rationale**: o servidor não pode depender de Flutter (princípio I) e o `core` depende; um
  pacote Dart puro compartilhado evita duplicar o validador. O pacote `yaml` é do time do Dart e
  entra só como dependência de teste.
- **Alternatives**: gerar código a partir do OpenAPI (dependências pesadas, princípio X);
  validador completo de JSON Schema de terceiros (mais dependências); duplicar o validador.

## R3. Endereço base e versão

- **Decision**: prefixo **`/v1`** em todas as rotas (`http://localhost:8080/v1` no servidor
  local). Versão do contrato **1.0.0** em `info.version`, no corpo de `GET /v1/health` e no
  cabeçalho `X-Contract-Version` de toda resposta. Histórico em `docs/API_CHANGELOG.md`.
- **Rationale**: o `/v1` já estava nas Assumptions da 001; a versão no cabeçalho deixa o app
  avisar (no futuro) quando o servidor estiver em versão incompatível.
- **Regra de compatibilidade (FR-008)**: campo opcional novo ou rota nova = MINOR; remover ou
  renomear campo/rota, mudar tipo ou significado = MAJOR e exige aprovação do dono; ajuste de
  texto = PATCH. O app MUST ignorar campos desconhecidos.
- **1.0.0 em relação ao contrato antigo (sem versão)** — mudanças incompatíveis registradas no
  histórico: prefixo `/v1`; valores em **R$** (preços novos no seed); `GET /orders/{id}` não
  altera mais o pedido; `paymentMethod` passa a ser `pix | credit | debit` (sem dinheiro); login com limite de tentativas (`429 account_locked`);
  `courier` com dados de Palmas-TO; pedir produto indisponível passa a dar
  `422 product_unavailable` (antes era aceito — bug do simulador).

## R4. Datas, dinheiro e paginação

- **Datas**: ISO 8601 em **UTC com `Z`** (`2026-12-02T14:30:00Z`), formato `date-time`. O app
  converte para o fuso de Palmas-TO (America/Araguaina, UTC−3) na exibição.
- **Dinheiro**: `number` com no máximo 2 casas, sempre em **R$** (contrato declara a moeda em
  `info.description` e no tipo `Money`). Servidor calcula em centavos (`int`) e o banco guarda
  `NUMERIC(10,2)`; o app só exibe (`R$ 14,90`) e nunca soma valores para mostrar total
  (princípio V).
- **Paginação** (FR-013), definida já na base para as listas das próximas ondas:
  `?page=1&pageSize=20` (padrão 20, máximo 50) → `{ "items": [...], "page", "pageSize",
  "total" }`. As listas atuais (categorias, produtos, promoções) seguem `{ "items": [...] }` sem
  paginação até alguma spec pedir.
- **Alternatives**: centavos inteiros no JSON (rejeitado pelo dono); cursor em vez de página
  (mais complexo, sem necessidade no volume de demonstração).

## R5. Envelope de erro e códigos da base

- **Decision**: `{ "error": { "code", "message", "details"? } }`. `details` é opcional e
  estruturado: `fields` (lista `{ field, rule }`) no `validation_error`; outras specs
  acrescentam chaves (ex.: `retryAfterSeconds` no bloqueio da 005).
- Códigos **novos da base**: `405 method_not_allowed`, `413 payload_too_large`,
  `415 unsupported_media_type`, `422 product_unavailable`, `422 invalid_payment_method`,
  `403 demo_disabled`, `500 internal_error`, `503 service_unavailable` (banco fora),
  `422 idempotency_key_reused` (mesma chave de pedido com corpo diferente — R11).
  `429 account_locked` (5 senhas erradas seguidas → bloqueio de 15 min, com
  `details.retryAfterSeconds`; decisão do dono em 2026-12-02 de trazer o limite da 005 para a base,
  constitution VIII).
  `401 unauthorized` cobre token ausente, inválido, **expirado** ou após logout.
- Mensagens **nunca** revelam consulta, tabela, pilha ou caminho de arquivo (FR-015).
- Do lado do app (não vem do servidor): `0 network_error` (sem conexão) e `0 timeout`
  (sem resposta em 10 s, igual ao limite da 004).

## R6. Autenticação das rotas

- **Decision**: `Authorization: Bearer <token>`. Token **opaco, aleatório** (32 bytes de
  `Random.secure`, base64url), guardado no banco só como **hash SHA-256**, com validade
  (`SESSION_TTL_HOURS`, padrão 24 h). Expirado → `401 unauthorized`.
- **Públicas**: `POST /auth/login`, `GET /health`. Demais rotas exigem login.
- **Limite de tentativas (base, constitution VIII)**: 5 senhas erradas **seguidas** na mesma conta
  → conta bloqueada para login por **15 minutos** (igual à 005 FR-011); durante o bloqueio, até
  a senha certa recebe `429 account_locked` com `details.retryAfterSeconds`; um login certo zera
  o contador. ~~E-mail inexistente recebe sempre `401 invalid_credentials` (não revela se a conta
  existe nem cria bloqueio).~~ → as falhas são contadas **pelo e-mail digitado** (normalizado),
  exista a conta ou não, e o bloqueio vale igual para qualquer e-mail; o login de e-mail
  inexistente roda um bcrypt falso para o tempo de resposta ser igual (2026-12-02, decisão do dono
  — ver R11). A 005 só amplia (login por usuário, contas lembradas).
- Papéis (cliente/ADM/entregador) entram na onda 7 (024); a base já guarda o papel da conta
  (padrão `cliente`) para não precisar migrar dado depois.
- **Alternatives**: JWT (dependência e rotação de chaves sem ganho para um servidor local).

## R7. Operações de demonstração (002 base)

- `POST /v1/demo/orders/{id}/advance`: avança **uma** etapa do pedido do próprio cliente
  (`placed → preparing → on_the_way → delivered`; retirada pula `on_the_way`). Substitui o
  avanço escondido no `GET` (FR-007, SC-005). Marcada "Simulado".
- `POST /v1/demo/reset`: restaura o seed. Só existe com `DEMO_MODE=true` **e** cabeçalho
  `X-Demo-Key` igual a `DEMO_RESET_KEY` (variável de ambiente); senão `403 demo_disabled`
  (sem revelar se a chave estava errada). O mesmo reset também roda pela linha de comando
  (002, FR-004).
- `GET /v1/health`: `{ status, database, contractVersion, serverVersion, time }`; `200` com
  tudo ok, `503 service_unavailable` com o banco fora (002: "não fica meio no ar").

## R8. Segurança de texto (portão 1.5.0) — campos da base

| Campo | Onde | Regra no servidor |
|---|---|---|
| `email` | login | 3–254, formato de e-mail, sem caracteres de controle, minúsculas |
| `password` | login | 6–128; nunca registrado em log |
| `q` | `GET /products` | 0–60, caracteres de controle removidos; busca parametrizada com `ILIKE` e `%`/`_` escapados |
| `categoryId`, `{id}` de produto/pedido | query/caminho | `^[a-z0-9_]{1,40}$` |
| `deliveryType` | quote/pedido | `deliver` \| `pick_up` |
| `paymentMethod` | pedido | `pix` \| `credit` \| `debit` |
| `items[].productId` / `size` / `quantity` | quote/pedido | id como acima; `S`\|`M`\|`L`; inteiro 1–20; 1–30 itens |
| `address.title` / `address.line` | pedido | 1–60 / 1–160, sem caracteres de controle |
| `Authorization`, `X-Demo-Key` | cabeçalhos | até 200; comparados em tempo constante |

Regras gerais: corpo até **64 KB** (`413`), `Content-Type: application/json` nos POST com
corpo (`415`), tipos errados viram `400 validation_error` (nunca erro interno — corrige o bug
do simulador atual), consultas **sempre parametrizadas**, saída só JSON, logs sem senha/token e
com quebras de linha neutralizadas. Testes maliciosos (009): `' OR '1'='1`,
`<script>alert(1)</script>`, `\r\n`, caracteres de controle, texto de 10 000 caracteres e
curingas `%`/`_` em cada campo acima.

## R9. Portão de acesso (1.6.0) — rotas restritas da base

| Rota | Exige | Registro | Teste de acesso negado |
|---|---|---|---|
| Todas, menos login e health | login válido | tentativa negada (rota, data/hora, sem token) | sem token, token inválido, token expirado, depois do logout |
| `GET /orders/{id}` | dono do pedido | — | pedido de outro cliente → `404 order_not_found` (sem confirmar que existe) |
| `POST /demo/orders/{id}/advance` | dono + modo demonstração | — | pedido de outro cliente → `404`; e não avança |
| `POST /demo/reset` | `DEMO_MODE` + `X-Demo-Key` | tentativa negada | sem modo, sem chave, chave errada → `403 demo_disabled` |

Rotas só de ADM e o registro de ações só de acréscimo entram na onda 7 (024).

## R10. Pilha do servidor (usada pela 002 base)

- Dart ≥ 3.6 (vem com o Flutter ≥ 3.27, inclusive na versão zip portátil).
- `shelf`, `shelf_router` (HTTP); `postgres` 3.x (consultas parametrizadas nativas);
  `bcrypt` (hash de senha, custo 10, pure Dart); `crypto` (SHA-256 do token); `test`. Todos de
  licença livre e dentro do princípio X ("só o necessário para HTTP, Postgres e hash").
- Postgres 16+ local: instalador normal ou **zip portátil** (binários do EnterpriseDB) em
  `%USERPROFILE%\tools\pgsql`, iniciado com `initdb`/`pg_ctl`, sem administrador. Docker Compose
  só como sugestão (constitution 1.7.1).
- CORS: middleware próprio (poucas linhas) para o app web em `localhost`.

## R11. Lições de sistemas semelhantes (pesquisa de 2026-12-02)

Pesquisa feita a pedido do dono, depois do analyze da onda 1, sobre falhas conhecidas de sistemas
de pedido e de login. Decisões do dono marcadas com **(dono)**.

| # | Falha conhecida | O que a pesquisa diz | Decisão na onda 1 |
|---|---|---|---|
| L1 | **Pedido duplicado** depois de tempo limite e nova tentativa | Tempo limite é ambíguo: o servidor pode ter criado o pedido e só a resposta se perdeu; repetir cria outro. Solução padrão: chave gerada pelo cliente e **reutilizada** em toda repetição, índice único no banco, resumo do corpo para recusar a mesma chave com outro corpo, e gravar a chave **na mesma transação** do pedido (senão sobra uma janela para duplicar). [AWS Builder Center](https://builder.aws.com/content/3KGUSXpxY9dqPo2xIlc9skWDl3S/the-request-succeeded-the-client-timed-out-then-it-sent-the-request-again), [OneUptime](https://oneuptime.com/blog/post/2026-07-29-prevent-duplicate-writes-after-client-timeout/view), [InfoWorld](https://www.infoworld.com/article/4191741/why-an-idempotency-key-isnt-an-idempotency-guarantee.html), [DEV (postmortem)](https://dev.to/darkbranchcore/how-we-eliminated-duplicate-orders-at-scale-a-python-post-mortem-from-eyecarewell-3fo2) | **(dono)** `Idempotency-Key` obrigatório no `POST /orders`; mesma chave e mesmo corpo → o mesmo pedido (`201`, `Idempotent-Replayed: true`); corpo diferente → `422 idempotency_key_reused`; guardada 24 h, na transação do pedido. O app gera a chave ao tocar em "Fazer pedido" e só troca quando o carrinho muda. |
| L2 | **Limite de tentativas revela quem tem conta** | A OWASP pede contar falhas também para contas que não existem, para o bloqueio não revelar quais existem; diferença de tempo (bcrypt só para conta real) também revela. [OWASP — Blocking Brute Force](https://owasp.org/www-community/controls/Blocking_Brute_Force_Attacks), [OWASP WSTG — Weak Lock Out](https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/04-Authentication_Testing/03-Testing_for_Weak_Lock_Out_Mechanism), [OWASP WSTG — Account Enumeration](https://owasp.org/www-project-web-security-testing-guide/stable/4-Web_Application_Security_Testing/03-Identity_Management_Testing/04-Testing_for_Account_Enumeration_and_Guessable_User_Account.html), [Django #20760](https://code.djangoproject.com/ticket/20760) | **(dono)** Contagem pelo e-mail digitado (normalizado), exista a conta ou não; mesmo `429` para qualquer e-mail; bcrypt falso para e-mail inexistente. |
| L3 | **Bloqueio proposital** da conta de outra pessoa | Bloqueio pode virar negação de serviço; a mitigação recomendada é bloqueio **temporário e curto**. [OWASP — DoS locking accounts](https://wiki.owasp.org/index.php/DoS_Testing:_Locking_Customer_Accounts), [NCC Group](https://nccgroup.com/media/g55j1i00/_login_service_security.pdf) | Mantido 15 min (curto); risco aceito e registrado. Limite por IP fica como ideia para a 005. |
| L4 | **Token no navegador** lido por script injetado | No Flutter web, `shared_preferences` e `flutter_secure_storage` gravam no `localStorage`, que qualquer script da página lê. Recomendam token em memória ou cookie `HttpOnly`. [DEV — JWT no Flutter web](https://dev.to/carminezacc/securely-storing-jwts-in-flutter-web-apps-2nal), [Serverpod](https://docs.serverpod.dev/next/concepts/authentication/web-authentication), [Strivacity](https://docs.strivacity.com/docs/secure-coding-guidance) | Na onda 1 o token fica **só em memória** (como hoje); nada em `localStorage`. **Nota para a 005**: a "conta lembrada" precisa escolher entre memória, cookie `HttpOnly` ou armazenamento seguro do celular — decisão do dono na 005. |
| L5 | **Repetição em massa** quando o servidor volta | Repetir em intervalo fixo sincroniza os clientes; recomendam espaçar (exponencial), limitar e variar (jitter). [AWS — Backoff and Jitter](https://aws.amazon.com/blogs/architecture/exponential-backoff-and-jitter/), [AWS Builders' Library](https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter), [AWS Well-Architected REL05-BP03](https://docs.aws.amazon.com/wellarchitected/latest/framework/rel_mitigate_interaction_failure_limit_retries.html) | **(dono)** Volta da rede: 3 s, 6 s, 12 s, até 15 s, ±20 %; no navegador, checa na hora no evento `online` (004 research B3). Repetição automática **só** para leituras; o pedido só repete por toque e sempre com a mesma chave (L1). |
| L6 | **Atualização perdida** em mudanças de status simultâneas | Com o isolamento padrão do Postgres, duas transições ao mesmo tempo podem se sobrepor; travar a linha (`SELECT … FOR UPDATE`) **e** revalidar a transição depois do lock. [thoughtbot](https://thoughtbot.com/blog/inserting-state-transitions-in-postgres), [Postgres Cookbook](https://dsbasko.github.io/postgres-cookbook/en/05-transactions-and-mvcc/05-03-row-locks-and-lost-updates/) | `advance` e contador de tentativas com a linha travada na transação; transações curtas, sem chamada externa dentro (002 research S11). |
| L7 | **Tempo limite no web não cancela** a requisição | No navegador o tempo limite é "melhor esforço": a resposta pode chegar depois. [dart-lang/http](https://www.github.com/dart-lang/http/issues), [dio](https://pub.dev/documentation/dio/latest/) | Respostas que chegam depois do tempo limite são **descartadas** pelo controller (004 T007) e o servidor protege o pedido pela chave (L1). |

Sem achado específico de postmortem de app de delivery de comida com duplicação; as fontes são
guias de engenharia e um postmortem de e-commerce. Fontes conferidas pelos resumos da busca.
