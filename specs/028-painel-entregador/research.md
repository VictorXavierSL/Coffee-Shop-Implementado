# Research — 028 (Painel do entregador)

- **R1 — Login só com senha.** Mesma regra da 024 (R3) para o papel `entregador`, com um código só
  para os dois papéis, `staff_password_only`; o app escolhe o texto pelo `details.role` ("Contas ADM
  entram só com senha." ou "Contas de entregador entram só com senha.").
- **R2 — Pegar é atômico.** `UPDATE orders SET courier_id = @me, picked_at = now() WHERE id = @id
  AND courier_id IS NULL AND status = 'awaiting_courier' AND (SELECT count(*) … ) < 3 RETURNING`;
  vazio → `409 already_taken` ou `409 courier_limit`.
- **R3 — Posição.** `POST /courier/position { lat, lng, at }` a cada 10 s; recusa fora do retângulo
  de Palmas (-10.5..-9.95, -48.5..-48.15) ou velocidade > 150 km/h desde o ponto anterior (ignora,
  `202 ignored`). Guarda em `courier_positions`; apagados 24 h depois da conclusão.
- **R4 — Mapa do cliente.** `GET /orders/{id}/map` usa o último ponto real com menos de 30 s
  (`courierPosition.source: "gps"`); senão a simulada (`"simulated"`).
- **R5 — Marcações idempotentes.** `POST /courier/deliveries/{id}/marks { markId, kind, at }` com
  `kind ∈ arrived | received | absent | refused | retry`; `markId` único na tabela `delivery_marks`;
  repetido → devolve o resultado da primeira.
- **R6 — Ausente.** Não cancela: abre ou atualiza a revisão (`not_received`, prioridade 2, ou
  `divergence`, prioridade 1, se o cliente confirmou); a entrega fica com `retry_available`;
  "Tentar de novo" → `on_the_way` e zera o prazo do `at_door`.
- **R7 — Pacotes.** `geolocator` (posição e permissão) e `url_launcher` (`geo:`/Google Maps). Ambos
  atrás de interfaces (`LocationSource`, `NavigationLauncher`) para os testes.
- **R8 — Celular e navegador.** Android/iOS: `geolocator` com o GPS real. Navegador (`kIsWeb`): sem
  pedir localização; o servidor usa a posição simulada da 008 e o app mostra "Posição simulada".
