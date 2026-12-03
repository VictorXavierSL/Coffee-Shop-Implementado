# Quickstart — validar a 001 base (contrato)

Guia de validação depois do implement. Detalhes de rotas: [contracts/openapi.yaml](contracts/openapi.yaml);
entidades: [data-model.md](data-model.md).

## Pré-requisitos

- Flutter ≥ 3.27 (traz o Dart). Sem administrador: baixar o **zip oficial** do Flutter, extrair
  em `%USERPROFILE%\tools\flutter` e pôr `%USERPROFILE%\tools\flutter\bin` no PATH **do usuário**.
  Conferido em 2026-12-02: Flutter **3.50.1** (Dart 3.14.0) em `C:\Users\joaov\tools\flutter`,
  instalado pela skill `/ambiente-dev`. No 3.47+ o `material.dart` gera aviso de obsoleto, que
  fica desligado no `analysis_options.yaml` (decisão do dono).
- Para os cenários 4 e 5: o servidor da 002 base rodando (ver quickstart da 002). Postgres
  instalado ou **portátil** (zip) — Docker Compose é só uma sugestão.

## Cenários

1. **README evidente (US1, SC-001)** — abrir o README: a seção "Contrato da API" aparece no
   índice, antes de "Como rodar", com endereço base `/v1`, autenticação, envelope de erro,
   versão `1.0.0` e a tabela das 13 rotas (método, caminho, login, usada por, link). Responder
   as 5 perguntas do SC-001 em menos de 5 minutos.
2. **Contrato legível por máquina (FR-003)** — abrir `packages/api_contract/openapi.yaml` num
   visualizador OpenAPI (ex.: Swagger Editor): sem erros de validação.
3. **Verificação contra o simulador (US2, cenário 2)**
   ```bash
   cd packages/core && flutter test test/contract
   ```
   Esperado: todas as rotas passam; nenhum servidor é necessário.
4. **Verificação contra o servidor (US2, cenário 1)**
   ```bash
   cd packages/core
   flutter test test/contract --dart-define=CONTRACT_BASE_URL=http://localhost:8080/v1
   ```
   Esperado: o mesmo resultado do cenário 3.
5. **Divergência acusada (US2, cenário 3)** — mudar de propósito, num teste temporário, o
   `deliveryFee` do simulador para texto: a verificação falha mostrando
   `POST /orders/quote · deliveryFee · esperado number, veio string`. Desfazer.
6. **Leitura não altera estado (FR-007, SC-005)** — criar um pedido, chamar
   `GET /orders/{id}` três vezes: o `status` continua `placed`; `POST /demo/orders/{id}/advance`
   muda para `preparing`.
7. **Histórico (US4, SC-004)** — `docs/API_CHANGELOG.md` tem a 1.0.0 com data e a lista de
   mudanças incompatíveis (prefixo `/v1`, R$, `GET` sem efeito, formas de pagamento, produto
   indisponível).
8. **Segurança de texto (FR-015)** — os testes de contrato incluem os textos maliciosos de
   [research.md](research.md#r8-segurança-de-texto-portão-150--campos-da-base): todos voltam
   `400 validation_error` (ou lista vazia na busca), nunca `500`, e nenhuma mensagem mostra SQL,
   tabela ou pilha.

## Resultado da validação (implement da onda 1, 2026-12-02)

| Cenário | Resultado |
|---|---|
| 1. README evidente | ✅ seção "5. Contrato da API" antes de "Como rodar", com base `/v1`, autenticação, erro, versão 1.0.0 e as 13 rotas com link |
| 2. Contrato legível por máquina | ✅ `ContractDocument` carrega o `openapi.yaml` e resolve todos os `$ref` (teste "contrato carrega na versão 1.0.0 com as 13 rotas"). Não foi aberto no Swagger Editor (sem navegador nesta sessão) |
| 3. Verificação contra o simulador | ✅ `flutter test test/contract` verde em `packages/core` |
| 4. Verificação contra o servidor | ⏳ depois da 002 base |
| 5. Divergência acusada | ✅ teste do validador: `POST /orders/quote · deliveryFee · esperado number, veio string` |
| 6. Leitura não altera estado | ✅ teste da bateria "GET /orders/{id} não altera o pedido; só o avanço de demonstração muda" |
| 7. Histórico | ✅ `docs/API_CHANGELOG.md` com a 1.0.0 |
| 8. Segurança de texto | ✅ 7 textos maliciosos × 6 grupos de campos na bateria; nenhum `500` e nenhuma mensagem com detalhe interno |
