# Implementation Plan: Painel de ADM — Monitoramento (dashboard e status do servidor) — onda 7

**Branch**: `dev` (diretório `specs/027-adm-monitoramento`) | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Escopo**: quarta spec da onda 7, sobre a [024](../024-adm-base/plan.md) (portão, índices) e a
[025](../025-adm-operacao/plan.md) (custo do momento da compra). Contrato **1.6.0**, fatia da 027.

## Summary

- **Dashboard** (`admin_dashboard`): períodos Hoje, 7 dias, 30 dias e intervalo (até 1 ano), fuso
  de Palmas. Resumo calculado **pelo servidor** (FR-002): faturamento, descontos, reembolsos, taxas
  retidas, custo (do momento da venda, 025), lucro, pedidos e ticket médio; série por dia (por hora
  no "Hoje"); top 10 mais pedidos (unidades) e mais bem avaliados (só visíveis, mínimo 3); aviso "N
  produtos sem custo". O índice "Vendas do dia" da 024 abre aqui no "Hoje".
- **Regiões**: bairros por pedidos de entrega, clientes diferentes e faturamento; "Retirada na
  loja" numa linha separada; "Outros" sem bairro. O mapa (008) mostra um círculo por bairro no
  **centro do bairro** (geocodificado uma vez e guardado), com intensidade pelo número de pedidos —
  nunca o ponto de um endereço (LGPD).
- **Status do servidor** (`admin_status`): verde, amarelo ou vermelho para servidor, banco, mapa,
  CEP (plano B = amarelo) e os simulados (banco de pagamento, Pix, NFC-e, e-mail); tempo de resposta
  médio, pedidos por minuto, ligado desde, versões, fila de análise; erros das últimas 24 h por
  código. Atualiza a cada 30 s.

## Technical Context

**Storage**: migração `022_admin_monitoring.sql` ([data-model.md](data-model.md)): bairro do
momento da compra no pedido, centro dos bairros, eventos de erro e amostras de saúde (24 h).
**Gráficos**: sem dependência nova — `BarChart` e `LineChart` simples no DS com `CustomPainter`,
com os números também em texto (FR-007).
**Testing**: bateria "adm monitoramento 1.6.0" ([contrato](contracts/adm-monitoring-1.6.0.md)) com
os valores conferidos contra a soma direta do seed; ViewModels; datas maliciosas.

## Constitution Check

| Princípio | Situação |
|---|---|
| I–IV | OK. Cenas `admin_dashboard`, `admin_regions`, `admin_status`; DS: `MoneySummaryCard`, `BarChart`, `RankingList`, `HealthRow`. |
| V–VI | OK. Todo cálculo no servidor; fatia 027 do 1.6.0 antes do código. |
| VII | OK. Os simulados aparecem no status como "simulado". |
| VIII | OK. Erros sem dados pessoais (só código e contagem); mapa só por bairro. Datas validadas. |
| IX–X | OK. Nenhuma dependência nova (gráfico no DS). |
| README | Dashboard, regiões e status; regras do lucro. |

### Portão de segurança de texto (FR-009)

| Entrada | Servidor | Exibição |
|---|---|---|
| `period` | enum `today|7d|30d|custom` | — |
| `from`, `to` | datas ISO, `from ≤ to`, até 366 dias | — |
| Nomes de café e bairro | vêm do banco | `Text` |

Casos maliciosos (009): `from=2026-13-40`, `to` antes de `from`, intervalo de 10 anos,
`period=' OR 1=1`, bairro com `<script>` no endereço.

## Project Structure

```text
server/migrations/022_admin_monitoring.sql
server/lib/src/admin/dashboard_routes.dart       # resumo, série, rankings, regiões
server/lib/src/admin/status_routes.dart          # saúde dos serviços e erros de 24 h
server/lib/src/http/metrics.dart                 # tempo de resposta e contagem de erros (middleware)
packages/core/lib/src/api/mock_admin_monitoring.dart
packages/design_system/lib/src/components/money_summary_card/, bar_chart/, ranking_list/, health_row/
lib/scenes/admin_dashboard/, admin_regions/, admin_status/
```

## A confirmar com o dono (027)

- Nenhum item aberto.
