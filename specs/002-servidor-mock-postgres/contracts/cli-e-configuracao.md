# Contrato — linha de comando e configuração do servidor (002 base)

A API HTTP é a da 001: [../../001-contrato-api/contracts/openapi.yaml](../../001-contrato-api/contracts/openapi.yaml)
(no implement: `packages/api_contract/openapi.yaml`). Este arquivo define a outra interface
pública do servidor: comandos e variáveis de ambiente.

## Comandos (rodar dentro de `server/`)

| Comando | Faz | Saída de sucesso | Falha |
|---|---|---|---|
| `dart run bin/migrate.dart` | aplica as migrações pendentes em ordem | `Migrações aplicadas: 001_base` (ou `Nada a aplicar`) | código 1 + "Banco de dados indisponível em HOST:PORTA…" |
| `dart run bin/reset.dart` | migra, apaga os dados e aplica o seed base numa transação | `Dados de demonstração restaurados em N ms` | código 1 + motivo, sem pilha |
| `dart run bin/server.dart` | migra, faz o seed se o banco estiver vazio e sobe o HTTP | `Coffee Shop API 1.0.0 em http://0.0.0.0:8080/v1` | código 1 + "Banco de dados indisponível…" (não sobe pela metade) |
| `powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 init\|start\|stop\|status` (Windows) | Postgres portátil na pasta do usuário | mensagens curtas por ação | mensagem com o passo que falhou |
| `sh tool/pg_local.sh init\|start\|stop\|status` (macOS/Linux) | idem | idem | idem |

## Variáveis de ambiente (`server/.env.example`)

| Variável | Padrão no exemplo | Observação |
|---|---|---|
| `PORT` | `8080` | |
| `DATABASE_HOST` | `localhost` | |
| `DATABASE_PORT` | `5432` | |
| `DATABASE_NAME` | `coffee_shop` | testes usam `coffee_test` |
| `DATABASE_USER` | `coffee` | |
| `DATABASE_PASSWORD` | `troque-esta-senha` | o real fica só no `server/.env` (fora do git) |
| `SESSION_TTL_HOURS` | `24` | 1–720 |
| `DEMO_MODE` | `true` | `false` desliga as rotas `demo/*` |
| `DEMO_RESET_KEY` | *(vazio)* | vazio = `POST /demo/reset` sempre `403` |
| `BCRYPT_COST` | `10` | 4–14 |
| `SERVER_DEBUG_DELAY_MS` | `0` | 0–5000; atraso artificial em toda resposta, só com `DEMO_MODE=true` (para testar o loading da 004) |

Valor inválido → o servidor não sobe e diz qual variável está errada (sem mostrar o valor de
senhas).

## App

| `--dart-define` | Padrão | Uso |
|---|---|---|
| `API_BASE_URL` | web/iOS `http://localhost:8080/v1`; Android `http://10.0.2.2:8080/v1` | endereço do servidor |
| `USE_MOCK_API` | `false` | `true` usa o simulador em memória (sem servidor) |
