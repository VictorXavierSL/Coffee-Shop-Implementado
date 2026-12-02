---
name: ambiente-dev
description: Lista, confere, instala e remove os SDKs, apps e bancos de dados necessários para rodar o Coffee Shop (Mobile II) — Flutter/Dart, PostgreSQL, Git, Chrome, Android SDK e ferramentas opcionais (spec-kit, gh, Docker). Use quando o usuário quiser saber o que instalar, preparar uma máquina nova, conferir versões ou remover da máquina o que foi instalado para o projeto.
---

# Ambiente de desenvolvimento — Coffee Shop (Mobile II)

Lista do que é preciso para rodar o sistema (app Flutter + servidor Dart + Postgres) e, se o
usuário pedir, instala ou **remove** esses programas.

## Regras (OBRIGATÓRIO)

- **Nunca instalar nem remover nada sem confirmação explícita** do usuário, item por item
  (AskUserQuestion com a lista e o comando de cada um).
- Preferir **versões portáteis na pasta do usuário** (`%USERPROFILE%\tools` no Windows,
  `~/tools` no macOS/Linux), sem administrador. Se algo pedir administrador ou for bloqueado
  (antivírus, política, rede), **parar e avisar**; não contornar.
- Registrar tudo o que esta skill instalar no manifesto `~/tools/coffee-shop-ambiente.json`
  (`{ "itens": [{ "nome", "versao", "como", "caminho", "data" }] }`). Programa que **já existia**
  antes vai no manifesto com `"como": "ja_existia"` e **nunca** é removido por esta skill.
- Remover **só** o que está no manifesto como instalado por ela. Antes de apagar uma pasta,
  mostrar o caminho e o tamanho; nunca apagar fora de `~/tools` sem confirmar o caminho exato.
- **Dados do banco**: antes de remover o Postgres, avisar que a pasta de dados (`pgdata`) será
  apagada e oferecer `server/bin/reset.dart` ou um `pg_dump` antes.
- Conferir no repositório antes de afirmar versões: `pubspec.yaml` da raiz, de
  `packages/*` e de `server/`, e a seção "Servidor de demonstração" do README. Se divergirem
  desta lista, **o README prevalece**; avisar e propor atualizar esta skill.

## Modos

- **Sem argumento** ou `listar`: mostrar a tabela abaixo, separando obrigatório e opcional.
- `verificar`: rodar os comandos de versão e mostrar ✅/❌ e a versão de cada item.
- `instalar`: depois do `verificar`, propor instalar só o que falta (com os comandos) e
  perguntar.
- `remover`: ler o manifesto, listar o que foi instalado por esta skill (caminho, tamanho, PATH
  alterado) e perguntar item por item; depois desfazer as mudanças de PATH do usuário.

## O que é preciso

### Obrigatório

| Item | Versão | Para quê | Verificar | Instalação sugerida |
|---|---|---|---|---|
| **Git** | qualquer recente | baixar o repositório, branch `dev` | `git --version` | Windows: zip "PortableGit" em `~/tools/git` ou `winget install Git.Git`; macOS: `xcode-select --install`; Linux: gerenciador de pacotes |
| **Flutter SDK** (traz o **Dart**) | Flutter ≥ 3.27 / Dart ≥ 3.6 | app, `packages/core`, `packages/design_system`, `packages/api_contract` e o servidor em `server/` | `flutter --version`, `dart --version` | zip oficial (flutter.dev) extraído em `~/tools/flutter` e `~/tools/flutter/bin` no PATH do usuário; depois `flutter doctor` |
| **PostgreSQL** | 16+ | banco do servidor de demonstração | `psql --version` ou `~/tools/pgsql/bin/postgres --version` | zip de binários (EnterpriseDB) em `~/tools/pgsql`; iniciar com `server/tool/pg_local.ps1 init` e `start` (Windows) ou `server/tool/pg_local.sh` (macOS/Linux); dados em `~/tools/pgdata`, criado com `-E UTF8 --locale=C` |
| **Navegador Chrome** (ou Edge) | recente | rodar o app na web (`flutter run -d chrome`) | `flutter devices` | instalador do navegador |

### Para rodar no celular (escolher pelo menos um, ou usar só a web)

| Item | Para quê | Verificar | Observação |
|---|---|---|---|
| **Android Studio + Android SDK + emulador** | app no Android (servidor visto em `http://10.0.2.2:8080/v1`) | `flutter doctor` | instalação grande (~10 GB); `flutter doctor --android-licenses` |
| **Xcode** (só macOS) | app no simulador iOS | `xcodebuild -version` | pela App Store; precisa de administrador do Mac |

### Opcional

| Item | Para quê | Verificar | Observação |
|---|---|---|---|
| **PowerShell** | scripts do spec-kit (`.specify/scripts/powershell`) e `pg_local.ps1` | `pwsh --version` / `powershell` | já vem no Windows; no macOS/Linux instalar `pwsh` ou usar `--script sh` |
| **uv + specify-cli 1.4.5** | comandos `/speckit-*` (só para planejar specs) | `uv --version`, `specify --version` | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@v1.4.5` |
| **GitHub CLI (`gh`)** | abrir o PR `dev` → `main` | `gh --version` | precisa de `gh auth login` |
| **Docker + Compose** | **só sugestão**: Postgres por `server/docker-compose.yml` em vez do portátil | `docker compose version` | não é necessário (constitution 1.7.1) |

Não é preciso: Python e Node (o projeto não usa).

## Depois de instalar (rodar o sistema)

```bash
flutter pub get                                   # raiz
cd packages/core && flutter pub get && cd ../..
cd server && dart pub get                         # servidor
cp server/.env.example server/.env                # ajustar senha e DEMO_RESET_KEY
dart run server/bin/server.dart                   # migra, aplica o seed e sobe em :8080
flutter run -d chrome                             # app (API_BASE_URL padrão: localhost:8080/v1)
```

Testes: `flutter test` (raiz), `cd packages/core && flutter test`, `cd server && dart test`.

## Remoção (modo `remover`)

Ordem sugerida (sempre com confirmação item por item):

1. Parar o Postgres: `server/tool/pg_local.ps1 stop` (ou `pg_ctl -D ~/tools/pgdata stop`).
2. Apagar `~/tools/pgdata` (dados) e `~/tools/pgsql` (binários).
3. Apagar `~/tools/flutter` e os caches do Dart/Flutter, se o usuário quiser
   (`%LOCALAPPDATA%\Pub\Cache` ou `~/.pub-cache`, `~/.dart-tool`, `~/.flutter`).
4. Opcionais instalados pela skill: `uv tool uninstall specify-cli`; `winget uninstall` ou apagar
   a pasta portátil de `gh`/Git, conforme o manifesto.
5. Tirar do PATH do usuário as entradas adicionadas (Windows:
   `[Environment]::SetEnvironmentVariable('Path', <novo>, 'User')`; macOS/Linux: a linha do
   `~/.zshrc`/`~/.bashrc`).
6. Atualizar o manifesto (remover os itens) e mostrar o que sobrou.

Android Studio, Xcode, Chrome e Docker **não** são removidos por esta skill: indicar o
desinstalador do sistema, porque costumam ser usados por outros projetos.
