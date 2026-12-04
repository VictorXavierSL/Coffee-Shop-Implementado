# Research — 027 (Painel de ADM, monitoramento)

- **R1 — Fórmulas (FR-002).** Por pedido aprovado no período (pelo `created_at` em Palmas):
  faturamento = `payment_attempts.amount` aprovado; descontos = `orders.discount + coupon_discount`;
  reembolsos = `refunds.amount` concluídos com `updated_at` no período; taxas retidas =
  `retained_cancellation_fee + retained_delivery_fee`; custo = `Σ (unit_cost × qtd + extras_cost)`
  dos pedidos **não** cancelados antes do preparo; lucro = faturamento − reembolsos − custo.
- **R2 — Bairro do pedido.** `orders.address_district` gravado na criação (a partir de
  `addresses.district`); a migração preenche os antigos pela tabela `addresses` quando possível;
  sem bairro → "Outros".
- **R3 — Centro do bairro.** `district_centers (district, lat, lng)` geocodificado uma vez pelo
  provedor de mapa (008, com o mesmo cache e o mesmo limite de uso) ou preenchido pelo seed para os
  bairros do seed. O mapa recebe só esses centros e as contagens.
- **R4 — Saúde dos serviços.** A cada 30 s o servidor testa: banco (`SELECT 1`), mapa e CEP (o
  provedor responde? usou o plano B?) e marca os simulados como verdes "simulado". Guarda as
  amostras em `health_samples` (24 h; apagadas depois). Amarelo: > 1 s ou plano B.
- **R5 — Erros por código.** O middleware de erros grava `error_events (code, status, created_at)`
  sem conta, rota com id nem corpo; contagem das últimas 24 h.
- **R6 — Tempo médio e pedidos por minuto.** Janela de 5 min em memória (`metrics.dart`).
- **R7 — Gráfico.** `BarChart` no DS com `CustomPainter`; cada barra tem `Semantics` com o valor
  em R$ e a tabela de números aparece embaixo (FR-007).
