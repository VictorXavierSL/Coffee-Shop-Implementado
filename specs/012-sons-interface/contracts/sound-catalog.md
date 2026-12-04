# Contrato interno — catálogo de sons (012)

Não é rota de API: é o contrato entre o gerador (`tool/sounds`), os arquivos (`assets/sounds`), o
Design System (`AppSounds`, `SoundZone`) e o teste de sincronia.

## Sons de tela (id = animação) e os eventos que o manifest MUST trazer

| Id | Eventos (nome → marco da `AnimationTimeline`, ms da FR-014) |
|---|---|
| `coffee_steaming` | servido → 0 |
| `coffee_spilled` | cai 0 · bate 1152 · tomba 1440 · gotas 1620 · derrama 1728 · poça 2592 |
| `cup_empty` | colher 0 · colher 260 |
| `server_down` | cai 0 · bate 1000 · choque 1350/1460/1540/1710/1780/1970 · apaga 2010 |
| `no_internet` | aparece 0 · arcos 1000/1600/2200 |
| `no_internet_return` | arcos 0/200/400 · completo 900 · líquido 1250 · revelada 3150 |
| `payment_success` | sobe 0 · cheia 1500 · certo 1750 |
| `payment_failure` | fumaça 0 · X1 1750 · X2 1950 |
| `payment_exit_success` / `payment_exit_failure` | início 0 · fim 800 |
| `server_down_recover` | sobe 0 · letreiro 700 · pisca 750/850/920 · aceso 1000 · passa 1300 · revelada 3200 |
| `server_down_retry_fail` | tenta 300/400 · choque 600/700/760 · apaga 900 |
| `coffee_spilled_recover` | volta 0 · poça some 500 · de pé 1000 · passa 1000 · revelada 2900 |
| `coffee_spilled_retry_fail` | de pé 560 · balança 800/992 · tomba 1200 · cai 1600 |
| `cup_empty_recover` | enche 0 · cheio 900 · passa 900 · revelada 2800 |
| `coffee_pass` | entra 0 · revelada 1900 |
| `order_cancelled` | inclina 0 · tomba 600 · derrama 800 · poça 1800 · texto 2000 |
| `account_review` | chave 0 · voltas 400–2000 · para 2000 · texto 2200 |
| `account_blocked` | aparece 0 · grades descem 500 · batem 1000 · triste 1200 · texto 1500 |
| `delivery_at_door` | passa 0 · buzina 750/950 · fim 1900 |
| `search_bar_rise` | sobe 0 · topo 300–450 |
| `notification_in` | duas notas 0/120 (sem animação) |

Os nomes exatos dos marcos são os de `state_animation_id.dart` (DS); quando um nome de evento for
diferente, `sound_catalog.dart` traz a correspondência.

## Toques

70 ids `tap_<local>_<tipo>` (7 × 10). Duração ≤ 300 ms + cauda ≤ 500 ms. Volume ≈ 30% das telas.

## Regras que o teste MUST conferir

1. Todo id da tabela e os 70 toques existem em `assets/sounds/` e no manifest.
2. Para cada som de tela com animação, cada evento do manifest está a ≤ 50 ms do marco correspondente
   da `AnimationTimeline`, e não há marco com som sem evento nem evento sem marco.
3. Nenhum som de tela passa de 3,2 s; nenhum toque passa de 0,8 s com a cauda.
4. Ataque ≥ 3 ms (as primeiras amostras sobem sem salto).
5. `cue(id)` é chamado no mesmo frame em que o `AnimationController` começa (relógio falso).
