# Contrato interno — transições (013)

| Id | Movimento | Duração | Reduzir movimento | Som |
|---|---|---|---|---|
| `push` | entra pela direita; a anterior recua ~25% e escurece de leve | 300 ms | esmaecer 120 ms | `transition` |
| `pop` | inverso do `push` (também pelo gesto) | 300 ms | esmaecer 120 ms | `transition` |
| `tab_fade` | esmaecer cruzado só do conteúdo; barra fixa | 220 ms | direto | nenhum |
| `sheet_up` | sobe de baixo; fundo escurece | 300 ms | esmaecer 120 ms | `transition` |
| `fade_scale` | esmaecer com leve aproximação (0,96 → 1) | 300 ms | esmaecer 120 ms | nenhum |
| `product_hero` | foto do card cresce até a foto dos Detalhes | 300 ms | sem `Hero` (esmaecer) | `transition` |

Regras do teste: nenhuma passa de 350 ms; com `disableAnimations` nada desliza nem cresce; uma troca de
tela vinda de um toque toca só `transition`; com "Sons do app" desligado, nada toca.
