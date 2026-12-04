# Implementation Plan: Painel do entregador — onda 7

**Branch**: `dev` (diretório `specs/028-painel-entregador`) | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Escopo**: quinta spec da onda 7, depois da 024–027 (papel, auditoria, fila de revisão da 025,
lista de entregadores da 026). Contrato **1.6.0**, fatia da 028.

## Summary

O papel `entregador` entra **só com senha** (mesma regra do ADM, 024 R3) e cai no **Painel do
entregador** (`courier_home`): no celular com o GPS real; no navegador com a posição simulada da 008 e
o selo "Posição simulada" (decisão do dono, 2026-12-04).

- **Disponíveis**: pedidos de entrega em `awaiting_courier`, sem dados pessoais (bairro do pedido
  da 027, distância da loja, itens, tempo de espera). "Pegar entrega" atômico (`UPDATE … WHERE
  courier_id IS NULL`), limite de 3 por entregador; "Devolver" antes de iniciar.
- **Minhas entregas**: "Iniciar viagem" passa as pegas para `on_the_way` (016) e avisa o cliente
  (020). A entrega aberta mostra primeiro nome, endereço completo, itens com personalização e o mapa
  (008) com a posição do GPS, o destino e o trajeto; "Abrir no app de navegação".
- **GPS**: com permissão (texto da spec), posição a cada 10 s só com entrega em andamento; o
  servidor recusa ponto fora de Palmas ou com velocidade impossível (> 150 km/h). O mapa do cliente
  (008) usa a posição real se tiver menos de 30 s; senão, a simulada (plano B).
- **Chegada**: "Cheguei" → `at_door` (016) e as opções **Cliente recebeu**, **Cliente ausente**,
  **Recusado**, cada uma com "Confirmar: <opção>?". Recebeu = confirmação do entregador da 016.
  Ausente = **não cancela**: fila de revisão (grupo 2, ou divergência se o cliente já confirmou),
  "Tentar de novo" (volta a `on_the_way`, o prazo de 1 h só recomeça no próximo "Cheguei"). Recusado
  = regra da 016/017.
- **Designação pelo ADM** (024 FR-004, nota cruzada): designar e redesignar no detalhe do pedido do
  ADM, limite de 3 e só ativos; "Designada pelo ADM".
- **Sem internet**: marcações numa fila local com a hora real e um id único; o servidor aceita cada
  id uma vez (idempotente).
- Depois de concluída, o entregador vê só data, bairro e resultado; o trajeto é apagado 24 h depois.

## Technical Context

**Primary Dependencies (exceção da constitution 1.7.0, princípio X)**: `geolocator` (MIT, posição e
permissão) e `url_launcher` (BSD, abrir o app de navegação). Justificativa na constitution.
**Storage**: migração `023_courier.sql` ([data-model.md](data-model.md)).
**Testing**: bateria "entregador 1.6.0" ([contrato](contracts/courier-1.6.0.md)); ViewModels com
GPS e rede falsos; posições falsas e ids repetidos (robustos da onda 7).

## Constitution Check

| Princípio | Situação |
|---|---|
| I–IV | OK. Cenas `courier_home`, `courier_delivery`; DS: `DeliveryCard`, `BigActionButton` (botões grandes para a rua), `OutcomeSheet`; temas claro e escuro. |
| V–VI | OK. Fatia 028 do 1.6.0 antes do código. |
| VII | OK. A posição simulada da 008 vira plano B, documentada em `docs/SIMULACOES.md`. |
| VIII | OK. Papel conferido no banco; dados pessoais só durante a entrega; trajeto apagado em 24 h; validação dos pontos; marcações idempotentes. |
| X | **Exceção 1.7.0**: `geolocator` e `url_launcher`, só no painel do entregador. |
| README | Conta `entregador`, painel no celular (GPS) e no navegador (simulado), Política 3.0. |

### Portão de segurança de texto

Não há texto livre do entregador nesta spec (o chat é da 029). Entradas numéricas validadas:
`lat`/`lng` (faixa de Palmas), `at` (não no futuro, até 24 h atrás), `markId` (UUID).

## Project Structure

```text
server/migrations/023_courier.sql
server/lib/src/courier/courier_routes.dart       # disponíveis, pegar, devolver, iniciar, posição, marcações
server/lib/src/courier/position_guard.dart       # dentro de Palmas, velocidade possível
server/lib/src/admin/…                            # designar e redesignar (nota cruzada da 024)
server/lib/src/map/…                              # mapa do cliente usa a posição real recente
packages/core/lib/src/api/mock_courier.dart
lib/app/location/                                 # LocationSource (geolocator) por interface
lib/app/pending_marks.dart                        # fila local das marcações
lib/scenes/courier_home/, courier_delivery/
```

## Notas e divergências

- A 016 tinha "Não entregue" e "Cliente não atendeu"; a 028 os junta em **"Cliente ausente"**
  (clarify da 028). As operações de demonstração do entregador (016 FR-022) continuam, agora na
  aba Demonstração do ADM (024 US4).
- **FR-012** pede que a Política de Privacidade cite a localização do entregador: isso exige uma
  **nova versão da Política (3.0)**, que pede o aceite de novo a quem já aceitou a 2.0.

## Decidido com o dono (2026-12-04)

- **E-1 — Política 3.0**: publicada com o trecho da localização do entregador e da guarda do chat
  (029); o seed já traz o aceite das contas de demonstração; as outras aceitam no próximo login.
- **E-2 — Navegador também**: o painel abre no navegador com a posição simulada; GPS real só no
  celular.
