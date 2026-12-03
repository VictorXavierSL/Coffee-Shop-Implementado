# Research — 002 Servidor Mock Separado com Banco (parte BASE, onda 1)

Escopo: **002 base** (`specs/ONDAS.md`, "Partes"): banco, seed base, instruções para rodar,
restauração e detecção de fora do ar. Segue o contrato **1.0.0** da 001 base
([../001-contrato-api/contracts/openapi.yaml](../001-contrato-api/contracts/openapi.yaml)) e as
decisões de [../001-contrato-api/research.md](../001-contrato-api/research.md) (R3–R10). As
partes da FR-012 marcadas (016)…(030) entram nas suas ondas.

## S1. Onde fica o servidor

- **Decision**: pacote Dart puro em **`server/`** na raiz (fora de `packages/`, porque não é
  biblioteca do app), com `bin/server.dart` (sobe o HTTP), `bin/reset.dart` (restaura o seed)
  e `bin/migrate.dart` (cria/atualiza as tabelas).
- **Rationale**: princípio I ("pasta própria, fora do app") e V; roda com `dart run`, sem Flutter.
- **Alternatives**: `packages/server` (sugere ser dependência do app); repositório separado (o
  dono quer tudo neste repositório).

## S2. HTTP

- **Decision**: `shelf` + `shelf_router`, com `Pipeline` de middlewares próprios, nesta ordem:
  1. `requestId` + log seguro (método, rota sem query, status, tempo; sem corpo, sem token,
     quebras de linha neutralizadas);
  2. `errorBoundary` (qualquer exceção → `500 internal_error` sem detalhes; detalhe só no log);
  3. `cors` (origens `localhost`/`127.0.0.1` em qualquer porta, para o app web; **2026-12-02, decisão do dono:** também a rede local — 10.x, 172.16–31.x, 192.168.x — para o acesso pelo celular via link; a internet continua recusada);
  4. `contractVersion` (cabeçalho `X-Contract-Version: 1.0.0`);
  5. `bodyLimit` (64 KB → `413`) e `jsonOnly` (`415`);
  6. `auth` (Bearer → sessão válida; rotas públicas: `POST /auth/login`, `GET /health`,
     `POST /demo/reset`).
  Rota inexistente → `404 not_found`; método errado → `405 method_not_allowed`.
- **Porta**: `PORT` (padrão `8080`), escutando em `0.0.0.0` para o emulador Android
  (`10.0.2.2`) e o celular na mesma rede.

## S3. Banco e acesso

- **Decision**: Postgres 16+ com o pacote `postgres` 3.x. **Só** `Sql.named(...)` com
  parâmetros (`@email`), nunca texto concatenado; a busca usa `ILIKE @q ESCAPE '\'` com `%`, `_`
  e `\` escapados antes. Pool de conexões do próprio pacote.
- **Migrações**: arquivos `server/migrations/NNN_descricao.sql`, aplicados em ordem e
  registrados em `schema_migrations`; cada onda acrescenta arquivos (regra 2 das ondas).
- **Banco fora**: na subida, 5 tentativas com espera crescente; sem banco, o servidor **não
  sobe** e mostra "Banco de dados indisponível em HOST:PORTA. Veja o README, seção Servidor."
  (edge case: não fica "meio no ar"). Com o servidor no ar e o banco caindo: rotas → `503
  service_unavailable`; `GET /health` → `503`.
- **Alternatives**: ORM (dependência extra, princípio X); SQLite (a constitution pede Postgres).

## S4. Postgres sem administrador

- **Decision**: duas formas documentadas no README:
  1. **Portátil (recomendada nesta máquina)**: zip oficial de binários do Postgres para
     Windows extraído em `%USERPROFILE%\tools\pgsql`; `initdb -D %USERPROFILE%\tools\pgdata -U
     coffee -A scram-sha-256 -E UTF8 --locale=C --pwfile=...`, `pg_ctl -D ... -l pg.log start`,
     `createdb`. UTF-8 explícito: no Windows o padrão vem do sistema (ex.: WIN1252) e quebra
     acentos — ver S11.
     Nada é instalado no sistema, nada pede administrador.
  2. **Instalado** (quem tem o Postgres no sistema).
  3. **Sugestão**: `docker-compose.yml` opcional com o Postgres, para quem já usa Docker
     (constitution 1.7.1). Não é usado pelos testes nem pelo README principal.
- Scripts de ajuda `server/tool/pg_local.ps1` (Windows) e `server/tool/pg_local.sh`
  (macOS/Linux) com `init`, `start`, `stop`, `status`, rodando só na pasta do usuário.

## S5. Configuração e segredos

- **Decision**: variáveis de ambiente lidas por `Config.fromEnvironment()`; `server/.env.example`
  versionado; `server/.env` fora do git (o `.gitignore` já ignora `.env`). Um carregador
  simples de `.env` (poucas linhas, sem pacote) para facilitar no Windows.
- Variáveis: `PORT`, `DATABASE_HOST`, `DATABASE_PORT`, `DATABASE_NAME`, `DATABASE_USER`,
  `DATABASE_PASSWORD`, `SESSION_TTL_HOURS` (24), `DEMO_MODE` (`true` no exemplo),
  `DEMO_RESET_KEY` (vazio no exemplo → reset pela API desligado até alguém definir),
  `BCRYPT_COST` (10), `SERVER_DEBUG_DELAY_MS` (0; só com `DEMO_MODE`, para testar o loading da 004).

## S6. Senhas e sessões

- **Decision**: `bcrypt` (custo 10) para `password_hash`; o seed gera o hash na hora de
  restaurar (nada de hash fixo no repositório). Token: 32 bytes `Random.secure`, base64url;
  tabela `sessions` guarda `sha256(token)` (`crypto`), `user_id`, `expires_at`, `revoked_at`.
  Comparação de chave de demonstração em tempo constante.
- Login com credencial errada: mesma mensagem e tempo parecido (sempre roda o bcrypt, mesmo sem
  usuário). ~~O bloqueio por tentativas é da 005 (onda 2).~~ → **Limite de tentativas já na base**
  (decisão do dono, 2026-12-02): 5 senhas erradas seguidas → `locked_until = now() + 15 min` e
  `429 account_locked` com `details.retryAfterSeconds`; atualização atômica
  (`UPDATE … SET failed_attempts = failed_attempts + 1 … RETURNING`) para não perder contagem em
  requisições simultâneas; ~~e-mail inexistente não cria bloqueio~~ → contagem na tabela
  `login_attempts` pelo **e-mail digitado**, exista a conta ou não, e bcrypt contra um hash falso
  (gerado na subida) quando o e-mail não existe, para o tempo ser igual (2026-12-02, decisão do
  dono — S11). A 005 só amplia.

## S7. Seed e restauração

- **Decision**: seed em Dart (`server/lib/src/seed/seed_base.dart`) com os dados de
  [../001-contrato-api/data-model.md](../001-contrato-api/data-model.md#dados-de-demonstração-exemplos-do-contrato-e-seed-base-da-002)
  (preços aceitos pelo dono em 2026-12-02), mais 2 pedidos de histórico da Ana (um entregue, um
  de retirada). Aplicado na primeira subida quando o banco está vazio (FR-003).
- **Restaurar** (FR-004, SC-004 < 1 min): `dart run bin/reset.dart` (sempre disponível na
  máquina de quem roda) e `POST /v1/demo/reset` (só `DEMO_MODE` + chave). Ambos: numa transação,
  `TRUNCATE ... RESTART IDENTITY CASCADE` nas tabelas de dados e seed de novo.
- Avaliações e favoritos do seed (FR-003 cita avaliações) entram com a 006/019 (ondas 3 e 5); a
  base guarda `rating` e `review_count` no produto, como no contrato atual.

## S8. App: `HttpApiClient` e endereço configurável (FR-007)

- **Decision**: `HttpApiClient implements ApiClient` em `packages/core/lib/src/api/http_api_client.dart`
  com o pacote `http`; tempo limite de **10 s** (igual ao da 004 e ao SC-005); monta URL `baseUrl + path`
  com query codificada; erro de rede → `ApiException.network`, tempo esgotado →
  `ApiException.timeout`; respostas 5xx viram `ApiException` com `isServerDown = true`.
- Endereço: `--dart-define=API_BASE_URL=...`; sem ele, padrão por plataforma em
  `lib/app/api_config.dart`: web e iOS `http://localhost:8080/v1`, Android
  `http://10.0.2.2:8080/v1`. Opção `--dart-define=USE_MOCK_API=true` para rodar o app com o
  simulador (útil sem servidor). A troca acontece **só** em `lib/app/app_dependencies.dart`
  (princípio VI).

## S9. Fora do ar (US3, FR-008, FR-009, SC-005)

- **Decision**: classificação no `core`, tela na 003/004 (mesma onda):
  - `ApiException.isServerDown`: `network_error`, `timeout`, `500`, `502`, `503`, `504`;
  - `ApiException.isBusiness`: o resto (4xx), que mostra a mensagem do erro.
  - "Tentar novamente" repete a **mesma operação** (o ViewModel guarda a última ação) depois de um
    `GET /health` que responde `200`.
  - A separação "sem internet × servidor fora" é da 004 (FR-008 de lá); aqui só o servidor.
- Até a 004 ser implementada, os ViewModels usam a mensagem simples "Servidor fora do ar.
  Tente novamente." com o botão; a 004 troca pela inter tela.

## S10. Testes do servidor

- **Decision**: `dart test` em `server/test/`:
  - unidade (validação, preço em centavos, máquina de status, config) sem banco;
  - integração e contrato: o handler roda em processo contra um banco de teste
    (`DATABASE_NAME=coffee_test`); sem Postgres disponível, esses grupos são **pulados** com
    aviso (não falham), para não travar quem não tem banco;
  - a mesma bateria de contrato da 001 (`packages/api_contract`) valida as respostas.
- Persistência (US1 cenário 3, SC-003): teste que cria pedido, reinicia o handler (novo pool) e
  encontra o pedido.

## S11. Lições de sistemas semelhantes (pesquisa de 2026-12-02)

Aplicação no servidor das lições da [001 research R11](../001-contrato-api/research.md#r11-lições-de-sistemas-semelhantes-pesquisa-de-2026-12-02)
(fontes lá). Decisões do dono: pedido idempotente, bloqueio sem revelar contas, retry espaçado.

- **Pedido idempotente (L1)**: tabela `idempotency_keys` (data-model). Em `POST /orders`, numa
  única transação: procura `(user_id, key)`; se existe com o mesmo `request_hash` → devolve o
  pedido gravado (`201`, `Idempotent-Replayed: true`); com outro hash → `422
  idempotency_key_reused`; se não existe → cria o pedido **e** a chave na mesma transação (o índice
  único faz a segunda requisição simultânea esperar e então devolver o mesmo pedido). Chaves com
  mais de 24 h são apagadas na subida e no reset.
- **Bloqueio sem revelar contas (L2)**: tabela `login_attempts` pelo e-mail digitado; bcrypt falso
  para e-mail inexistente; a ordem é sempre: conferir bloqueio → bcrypt → atualizar contador, com
  a mesma resposta para conta real ou não.
- **Travas de linha (L6)**: `advance` usa `SELECT … FOR UPDATE` no pedido e revalida a transição
  depois da trava; transações curtas, sem chamada externa dentro (regra para as próximas ondas:
  CEP, mapa, pagamento ficam **fora** da transação).
- **Postgres portátil no Windows**: `initdb` com `-E UTF8 --locale=C` (o padrão do Windows vem do
  sistema, ex.: WIN1252); pastas sem espaço no caminho; `pg_ctl` sempre com `-l pg.log` e o script
  mostra as últimas linhas do log quando a subida falha ("could not start server" sem causa é o
  erro mais citado). Fontes: [Marc Nuri](https://blog.marcnuri.com/windows-postgresql-without-installation-portable),
  [onghu (PG16)](https://notepad.onghu.com/2024/portable-postgresql-on-windows-without-installation-pg16/),
  [kanad13/postgresql-windows-no-admin](https://github.com/kanad13/postgresql-windows-no-admin).
  Antivírus barrando os binários: não houve fonte; se acontecer, parar e avisar (regra do dono).
- **Conexão com o banco**: o pool do `postgres` 3.x substitui o antigo `postgres_pool`
  (descontinuado — [pub.dev](https://pub.dev/packages/postgres_pool/score)); conexão fechada
  durante uma requisição vira `503 service_unavailable` (nunca `500` com detalhe) e a próxima
  requisição abre outra conexão; `statement_timeout` de 5 s por consulta para nenhuma requisição
  passar dos 10 s do app.
