# Quickstart: Notificações no App (020)

## Pré-requisitos

- Servidor migrado até `016_notifications.sql`; entrar como `ana` / `123456`.
- **Resposta do dono para A-1** (sino em cima × aba "Notificações" da barra inferior): os cenários
  falam da **porta das notificações**, que é o que ficar decidido.

## Cenários na tela

1. **Contador**: pagar um pedido → em até 10 s a porta das notificações mostra "1"; abrir a lista
   → "Pedido confirmado", destacada, "há 1 min".
2. **Tocar**: tocar na notificação → marca como lida e abre o detalhamento do pedido.
3. **Aviso curto**: com o app no cardápio, avançar o pedido pela demonstração → aviso "Seu pedido
   saiu para entrega" por 4 s; tocar abre o detalhamento. Com o detalhamento desse pedido aberto,
   o aviso não aparece.
4. **Durante animação**: com a animação da porta tocando, o aviso espera o fim.
5. **Pix**: gerar um Pix e chamar `/demo/pix/{id}/expiring` → "Seu Pix expira em 2 minutos", que
   abre a tela do Pix.
6. **Divergência**: confirmar o recebimento e marcar "ausente" pela demonstração → nenhuma
   notificação nova.
7. **Marcar todas como lidas**: o contador zera.
8. **Falha**: parar o servidor → o contador mantém o número, sem tela de erro; a lista mostra a
   inter tela da 004.

## Comandos de teste

```bash
flutter analyze
flutter test                               # ViewModel da lista, NotificationPoller, regra do aviso curto
cd packages/core && flutter test           # bateria 1.4.0 (notificações) contra o simulador
cd packages/api_contract && dart test      # bateria contra o servidor
```
