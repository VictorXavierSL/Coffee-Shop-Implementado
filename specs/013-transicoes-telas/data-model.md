# Data Model — 013

| Entidade | Campos |
|---|---|
| Transição (`AppTransition`) | `id` (`push`, `pop`, `tab_fade`, `sheet_up`, `fade_scale`, `product_hero`), `duration`, `reducedDuration`, `curve`, `sound` (`transition` ou nenhum) |
| Rota sem som | nome da rota em `RouteSettings` com o prefixo `silent:` (abas, Login→Home, loading, passagens) |
