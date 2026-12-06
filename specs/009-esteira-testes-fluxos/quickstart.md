# Quickstart: 009 — Esteira de testes (onda 9)

**Plan**: [plan.md](plan.md)

## Pré-requisitos

- Flutter 3.50 / Dart 3.14 e o Postgres local rodando (`/ambiente-dev verificar`).
- `server/.env` configurado como para o servidor de demonstração (a esteira não o lê; quem lê é o
  servidor).

## Rodar

```powershell
# Windows
./tool/esteira.ps1                    # tudo
./tool/esteira.ps1 -Etapa e2e         # só os fluxos de ponta a ponta
./tool/esteira.ps1 -Repetir 10        # SC-003
./tool/esteira.ps1 -Etapa servico-real   # mapa e CEP reais, só à mão (A-2)
```

```bash
# Linux, macOS e GitHub Actions
./tool/esteira.sh
./tool/esteira.sh --etapa e2e
```

Se a política de execução do PowerShell bloquear o script (já aconteceu com o `pg_local.ps1`, ponto
75), rode com `powershell -ExecutionPolicy Bypass -File tool/esteira.ps1`, só para esse processo.

## Cenários de conferência

1. **Tudo verde**: a esteira termina com código 0 e `build/esteira/relatorio.md` mostra cada etapa ✅
   com o tempo; total < 15 min (SC-002).
2. **Fluxo quebrado** (US1 cenário 2): trocar, numa cópia local, o texto esperado de um passo (por
   exemplo, "Compra concluída!" no fluxo do pagamento aprovado). A esteira sai com código ≠ 0 e o
   relatório diz "Fluxo **pagamento aprovado**, passo **ver o resultado**". Desfazer a troca.
3. **Banco de demonstração intacto**: depois da esteira, o `coffee_shop` continua como estava (a
   esteira usa só o `coffee_esteira`).
4. **Sorteios fixos**: duas rodadas seguidas dão o mesmo resultado em todos os fluxos.
5. **Campo novo sem regra**: acrescentar um campo `string` de teste num corpo do `openapi.yaml` faz a
   etapa de textos maliciosos falhar com "campo sem regra". Desfazer.
6. **Rota nova sem regra de acesso**: o mesmo com um caminho novo e a etapa de acesso negado.
7. **GitHub Actions** (US2): um push na `dev` mostra o ✓ ou o ✗ no commit; um PR para a `main` mostra
   a esteira como verificação; o relatório fica nos artefatos.
8. **10 seguidas** (SC-003): `-Repetir 10` sem nenhuma falha.
