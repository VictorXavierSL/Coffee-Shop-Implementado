# Quickstart — validar a 002 base (servidor separado)

Comandos e variáveis: [contracts/cli-e-configuracao.md](contracts/cli-e-configuracao.md).
Tabelas e seed: [data-model.md](data-model.md).

## Pré-requisitos (sem administrador)

- Flutter ≥ 3.27 (traz o Dart) — zip oficial em `%USERPROFILE%\tools\flutter`, PATH do usuário.
- Postgres 16+ — **portátil**: zip de binários em `%USERPROFILE%\tools\pgsql`, iniciado com
  `server/tool/pg_local.ps1`. Ou instalado no sistema. Docker Compose é só sugestão
  (`docker-compose.yml` opcional).

## Cenários

1. **Subir do zero (US1, SC-001 ≤ 15 min)** — seguindo só o README:
   ```powershell
   cd server
   copy .env.example .env        # e trocar DATABASE_PASSWORD
   powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 init
   powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 start
   dart pub get
   dart run bin/server.dart
   ```
   Esperado: `Coffee Shop API 1.0.0 em http://0.0.0.0:8080/v1`; `GET /v1/health` → `200`
   com `database: ok`.
2. **App com o servidor (US1 cenário 2)** — `flutter run -d chrome` (ou emulador Android):
   login `ana@coffee.dev` / `123456`, Home com 7 cafés em R$, detalhes, pedido e
   acompanhamento (o "Atualizar status" avança pelo `demo/advance`).
3. **Persistência (US1 cenário 3, SC-003)** — criar um pedido, parar e subir o servidor:
   o pedido continua lá.
4. **Restaurar (US2, SC-004 < 1 min)** — `dart run bin/reset.dart`: só restam os dados do seed
   (o pedido do cenário 3 some; `ord_1001` e `ord_1002` voltam).
5. **Fora do ar (US3, SC-005)** — com o app aberto, parar o servidor e tocar em algo: em até
   10 s aparece o aviso de fora do ar (até a 004: mensagem simples com "Tentar novamente");
   subir o servidor e tocar em "Tentar novamente": a ação continua. Senha errada mostra
   "E-mail ou senha incorretos.", não o aviso.
6. **Banco fora na subida (edge case)** — `pg_local.ps1 stop` e `dart run bin/server.dart`:
   mensagem clara e código de saída 1, sem servidor "meio no ar".
7. **Testes sem servidor (US4, SC-006)** — `flutter test` na raiz e em `packages/core` com o
   servidor parado: tudo verde.
8. **Contrato contra o servidor (001 cenário 4)** —
   `cd packages/core && flutter test test/contract --dart-define=CONTRACT_BASE_URL=http://localhost:8080/v1`
   e `cd server && dart test`: verdes.

## Resultado (2026-12-02, Windows 10, Flutter 3.50.1 / Dart 3.14.0, PostgreSQL 18.7 portátil)

| Cenário | Resultado |
|---|---|
| 1. Subir do zero | ✅ `pg_local.ps1 init`/`start`, `dart run bin/server.dart` → migração, seed e `Coffee Shop API 1.0.0 em http://0.0.0.0:8080/v1`; `GET /v1/health` → `200`, `database: ok`, `X-Contract-Version: 1.0.0` |
| 2. App com o servidor | ⏳ falta conferir na tela (o dono vai testar pelo navegador/celular); `flutter build web` compila |
| 3. Persistência | ✅ pedido criado por `curl`, servidor parado e subido de novo: o pedido continua (`placed`) |
| 4. Restaurar | ✅ `dart run bin/reset.dart` em 0,24 s; o pedido do cenário 3 some (`404`) |
| 5. Fora do ar | ⏳ falta conferir na tela; coberto por testes das ViewModels (`test/scenes/server_down_test.dart`) |
| 6. Banco fora na subida | ✅ código 1 e "Banco de dados indisponível em localhost:PORTA" (`server/test/integration/database_down_test.dart`) |
| 7. Testes sem servidor | ✅ com servidor e Postgres parados: raiz 27, `core` 96, `server` 24 + 4 grupos pulados ("Postgres não disponível") |
| 8. Contrato contra o servidor | ✅ por HTTP: 73 verdes e 4 pulados (relógio e modo desligado, cobertos no `server/`); `cd server && dart test`: 115 verdes |

Nota: a bateria única foi movida para `packages/api_contract/lib/src/contract_suite.dart` (Dart puro)
para o servidor rodá-la contra o próprio handler. Para a bateria por HTTP, passe também
`--dart-define=CONTRACT_DEMO_KEY=<DEMO_RESET_KEY>` (restaura o seed antes de cada teste).
