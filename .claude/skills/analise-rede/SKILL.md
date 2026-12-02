---
name: analise-rede
description: Analisa a rede atual (endereço, proxy, firewall, permissão de administrador, saída para os serviços do projeto e entrada na porta do servidor) e aponta o que bloqueia rodar e compartilhar o servidor do Coffee Shop (Mobile II) com colegas. Use quando o usuário quiser verificar bloqueios da rede, saber se colegas conseguem acessar o servidor ou escolher entre rede local, túnel ou nuvem.
---

# Análise da rede — Coffee Shop (Mobile II)

## Regras

- O script é **só leitura** e não precisa de administrador: não instala nada, não muda o
  firewall, o proxy nem o PATH.
- O teste de entrada (`-Escutar`) abre por alguns segundos um ouvinte TCP na porta do servidor.
  **Só rodar com a confirmação do usuário.** Fecha sozinho no fim.
- Não enviar o IP, o nome da rede nem dados da instituição para serviços externos. O teste de
  saída só abre conexões TCP com os serviços que o projeto já usa.
- Se algo estiver bloqueado, **explicar e sugerir**; não contornar o bloqueio. Expor um serviço
  na rede da instituição pode ser contra a regra dela: sugerir perguntar à TI.
- Escolher entre rede local, túnel ou nuvem é decisão do usuário. Se mudar a 002 ou a
  constitution, perguntar antes e seguir o fluxo do spec-kit (o README prevalece).

## Como rodar

Windows:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/analise-rede/analise-rede.ps1
# teste de entrada por 60 s (um colega roda: Test-NetConnection <IP> -Port 8080)
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/analise-rede/analise-rede.ps1 -Escutar 60
```

macOS/Linux (sem script): `ip addr` ou `ifconfig`, `env | grep -i proxy`,
`nc -vz -w 4 <host> <porta>` para cada serviço da seção 5 e, para a entrada, `nc -l 8080` com o
colega rodando `nc -vz <IP> 8080`.

## Como ler o resultado

| Sinal | O que significa | Consequência |
|---|---|---|
| Perfil `DomainAuthenticated` | rede gerenciada pela instituição (políticas de grupo) | o firewall e o proxy seguem regras da TI |
| `administrador: False` e sem regra de entrada na porta | não dá para liberar a porta no Firewall do Windows | colegas **não** acessam o servidor pela rede local (a menos que a TI libere) |
| Teste de entrada com 0 conexões | firewall ou isolamento entre aparelhos (comum no Wi-Fi) | usar túnel ou nuvem |
| Túnel (`argotunnel`/`ngrok`) OK | conexões de saída liberadas | **túnel** é viável sem administrador |
| `FALHA` em `storage.googleapis.com`, `pub.dev` ou `get.enterprisedb.com` | instalar Flutter, pacotes ou Postgres vai falhar nessa rede | baixar em outra rede (ex.: em casa) e trazer os zips |
| Certificado HTTPS emitido pela instituição (não por uma CA pública) | inspeção de TLS | `dart pub get` e `flutter` podem falhar por certificado; pedir o certificado à TI |
| Proxy configurado | a saída passa por um proxy | definir `HTTP_PROXY`/`HTTPS_PROXY` para o Flutter e o Dart |

## Opções para os colegas testarem

1. **Rede local**: o servidor escuta em `0.0.0.0:8080` e os colegas usam
   `API_BASE_URL=http://<IP>:8080/v1`. Precisa de entrada liberada (teste da seção 7).
2. **Túnel** (`cloudflared`, portátil, sem administrador): endereço `https://…` público. O
   servidor fica na internet: reset desligado ou com chave forte e só dados de demonstração.
3. **Nuvem gratuita**: servidor e Postgres fora da faculdade. Muda a constitution 1.7.1 (Postgres
   local) e precisa da decisão do dono.

Qualquer opção pede, na 002, endereço de escuta e origens de CORS configuráveis (hoje só
`localhost`).

## Histórico de análises

| Data | Rede | Resultado |
|---|---|---|
| 2026-12-02 | Faculdade (cabo, perfil de domínio, sem proxy) | Saída liberada para todos os serviços (GitHub, Flutter, pub.dev, Postgres, Claude, Android SDK, Docker Hub, ViaCEP, OpenStreetMap, Cloudflare Tunnel nas portas 7844 e 443, ngrok); HTTPS sem inspeção (certificado do Google). Sem administrador e sem regra de entrada na 8080: a rede local provavelmente bloqueia os colegas (teste de entrada não feito). Escutar na 8080 funciona e a porta está livre. Melhor opção: **túnel**. |

Ao rodar de novo, acrescentar uma linha (sem IP nem nome da rede).
