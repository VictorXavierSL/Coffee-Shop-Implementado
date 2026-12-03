#!/bin/sh
# Postgres portátil para o servidor do Coffee Shop (macOS/Linux, sem administrador).
#
# Uso (dentro de server/):  sh tool/pg_local.sh init|start|stop|status
#
# Binários: ~/tools/pgsql (ou PG_HOME) · Dados: ~/tools/pgdata (ou PG_DATA) · Log: ~/tools/pg.log
# Usuário, senha, porta e nomes dos bancos vêm de server/.env (copie de .env.example).
# Este script NÃO baixa nada: se os binários faltarem, ele só avisa.
set -eu

ACTION="${1:-status}"
TOOLS="$HOME/tools"
PG_HOME="${PG_HOME:-$TOOLS/pgsql}"
PG_BIN="$PG_HOME/bin"
DATA="${PG_DATA:-$TOOLS/pgdata}"
LOG="$TOOLS/pg.log"
SERVER_DIR="$(cd "$(dirname "$0")/.." && pwd)"

fail() { echo "ERRO: $1" >&2; exit 1; }

case "$PG_HOME$DATA$LOG" in *" "*) fail "caminho com espaço; o Postgres portátil falha com espaço. Use PG_HOME/PG_DATA sem espaço." ;; esac

# Binários: os da pasta portátil ou os do sistema (pg_ctl no PATH).
if [ -x "$PG_BIN/pg_ctl" ]; then BIN="$PG_BIN/"
elif command -v pg_ctl >/dev/null 2>&1; then BIN=""
else fail "binários do Postgres não encontrados em $PG_BIN nem no PATH. Veja o README, seção Servidor de demonstração."
fi

[ -f "$SERVER_DIR/.env" ] || fail "server/.env não existe. Copie server/.env.example para server/.env e troque DATABASE_PASSWORD."
get() { v=$(grep -E "^$1=" "$SERVER_DIR/.env" | tail -n 1 | cut -d= -f2- | tr -d '"' | tr -d '\r'); [ -n "$v" ] && echo "$v" || echo "$2"; }
PORT=$(get DATABASE_PORT 5432)
DB_USER=$(get DATABASE_USER coffee)
PASSWORD=$(get DATABASE_PASSWORD "")
DB_NAME=$(get DATABASE_NAME coffee_shop)

running() { "${BIN}pg_ctl" -D "$DATA" status >/dev/null 2>&1; }

start_pg() {
  if running; then echo "Postgres já está rodando (porta $PORT)."; return; fi
  if ! "${BIN}pg_ctl" -D "$DATA" -l "$LOG" -o "-p $PORT" -w start >/dev/null; then
    echo "O Postgres não subiu. Últimas linhas de $LOG:" >&2
    [ -f "$LOG" ] && tail -n 20 "$LOG" >&2
    exit 1
  fi
  echo "Postgres rodando na porta $PORT (dados em $DATA, log em $LOG)."
}

create_db() {
  export PGPASSWORD="$PASSWORD"
  if [ "$("${BIN}psql" -h localhost -p "$PORT" -U "$DB_USER" -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = '$1'")" = "1" ]; then
    echo "Banco $1 já existe."; return
  fi
  "${BIN}createdb" -h localhost -p "$PORT" -U "$DB_USER" -E UTF8 "$1" || fail "não consegui criar o banco $1."
  echo "Banco $1 criado."
}

case "$ACTION" in
  init)
    { [ -z "$PASSWORD" ] || [ "$PASSWORD" = "troque-esta-senha" ]; } && fail "defina DATABASE_PASSWORD em server/.env (não use o valor do exemplo)."
    if [ -f "$DATA/PG_VERSION" ]; then
      echo "Pasta de dados já inicializada em $DATA."
    else
      mkdir -p "$TOOLS"
      PWFILE=$(mktemp)
      printf '%s' "$PASSWORD" > "$PWFILE"
      "${BIN}initdb" -D "$DATA" -U "$DB_USER" -A scram-sha-256 -E UTF8 --locale=C --pwfile="$PWFILE" >/dev/null || { rm -f "$PWFILE"; fail "initdb falhou."; }
      rm -f "$PWFILE"
      echo "Pasta de dados criada em $DATA (UTF-8, usuário $DB_USER)."
    fi
    start_pg
    create_db "$DB_NAME"
    create_db coffee_test
    echo "Pronto. O Postgres ficou rodando; pare com: sh tool/pg_local.sh stop"
    ;;
  start) start_pg ;;
  stop)
    if running; then "${BIN}pg_ctl" -D "$DATA" stop -m fast >/dev/null; echo "Postgres parado."; else echo "Postgres já está parado."; fi
    ;;
  status)
    if running; then echo "Postgres rodando (porta $PORT, dados em $DATA)."; else echo "Postgres parado (dados em $DATA)."; fi
    ;;
  *) fail "ação desconhecida: $ACTION (use init, start, stop ou status)" ;;
esac
