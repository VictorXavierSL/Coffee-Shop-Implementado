# Contrato 1.6.0 — fatia da 028 (Painel do entregador)

Rotas `/courier/*` exigem papel `entregador` (conferido no banco).

| Método e caminho | Resposta | Erros |
|---|---|---|
| `GET /courier/available` | `{ items: [{ orderId, district, distanceM, itemCount, waitingMinutes }] }` | 403 |
| `POST /courier/deliveries/{id}/take` | `200 CourierDelivery` | `409 already_taken`, `409 courier_limit` |
| `POST /courier/deliveries/{id}/return` | `204` | `409 trip_started` |
| `POST /courier/trip/start` | `200 { items: CourierDelivery[] }` | `409 nothing_to_start` |
| `GET /courier/deliveries` | `{ items: CourierDelivery[] }` (em andamento: primeiro nome, endereço completo, itens) | — |
| `GET /courier/history?cursor` | `{ items: [{ date, district, result }] }` | — |
| `POST /courier/position` | `204` ou `202 { ignored: true }` | 400 |
| `POST /courier/deliveries/{id}/marks` `{ markId, kind, at }` | `200 CourierDelivery` | 400, `409 invalid_transition` |
| `POST /admin/orders/{id}/courier` `{ courierId }` (ADM) | `200 AdminOrder` | `409 courier_limit`, `409 courier_inactive` |

Mudanças: login, external, remembered e resume de entregador → `403 staff_password_only`
(`details.role`); `GET /orders/{id}/map` ganha `courierPosition.source: gps | simulated`.

## Regras da bateria

1. Cliente e ADM nas rotas `/courier/*` → `403`; entregador → `200`.
2. `available` sem nome nem endereço do cliente.
3. Dois `take` no mesmo pedido → um `200` e um `409 already_taken`; quarto pedido → `409 courier_limit`.
4. `trip/start` → pedidos em `on_the_way` e notificação ao cliente.
5. `position` fora de Palmas ou "pulando" → `202 ignored`; dentro → o mapa do cliente mostra `gps`.
6. `arrived` → `at_door`; `received` + "Recebi meu café" → concluído.
7. `absent` → não cancela; revisão grupo 2; `retry` → `on_the_way`. `absent` depois do "Recebi" →
   divergência (grupo 1); o cliente continua vendo "Pedido entregue".
8. `refused` → cancelado pela regra da 016/017.
9. Mesmo `markId` duas vezes → mesma resposta, uma marcação só.
10. Depois de concluída, `deliveries` não traz mais nome nem endereço; `history` só data, bairro e
    resultado.
11. ADM designa → aparece para o entregador com "Designada pelo ADM"; limite de 3 vale.
