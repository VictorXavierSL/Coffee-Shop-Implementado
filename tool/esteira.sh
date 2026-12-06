#!/usr/bin/env bash
# Esteira de testes do Coffee Shop (spec 009, onda 9) — Linux, macOS e GitHub Actions.
#
# Uso (na raiz do repositório):
#   ./tool/esteira.sh                       # tudo
#   ./tool/esteira.sh --etapa e2e           # só uma etapa
#   ./tool/esteira.sh --repetir 10          # repete a esteira (SC-003)
#   ./tool/esteira.sh --etapa servico-real  # mapa e CEP de verdade, só à mão (009 A-2)
#
# Mesmo comportamento do tool/esteira.ps1: banco próprio `coffee_esteira`, chave de reset gerada
# por rodada, servidor de teste numa porta livre com os sorteios fixos (research R3), etapas em
# ordem e relatório em build/esteira/. Este script NUNCA lê o server/.env (research R6).
set -uo pipefail

RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
SAIDA="$RAIZ/build/esteira"
ETAPA=""
REPETIR=1
while [ $# -gt 0 ]; do
  case "$1" in
    --etapa) ETAPA="$2"; shift 2 ;;
    --repetir) REPETIR="$2"; shift 2 ;;
    *) echo "Opção desconhecida: $1" >&2; exit 2 ;;
  esac
done

# nome|pasta|precisa do servidor|tem eventos|comando
ETAPAS=(
  "analise|.|0|0|flutter analyze --no-pub && (cd server && dart analyze) && (cd packages/api_contract && dart analyze)"
  "design_system|packages/design_system|0|1|flutter test --no-pub --machine"
  "core|packages/core|0|1|flutter test --no-pub --machine"
  "api_contract|packages/api_contract|0|1|dart test -r json"
  "servidor|server|0|1|dart test -r json -x portao -x servico-real"
  "maliciosos|server|0|1|dart test -r json test/integration/malicious_text_test.dart"
  "acesso|server|0|1|dart test -r json test/integration/access_denied_test.dart"
  "contrato_http|packages/core|1|1|flutter test --no-pub --machine test/contract/server_contract_test.dart --dart-define=CONTRACT_BASE_URL={URL} --dart-define=CONTRACT_DEMO_KEY={CHAVE}"
  "app|.|0|1|flutter test --no-pub --machine --exclude-tags e2e"
  "e2e|.|1|1|flutter test --no-pub --machine --tags e2e --concurrency=1 --dart-define=ESTEIRA_API_URL={URL} --dart-define=ESTEIRA_RESET_KEY={CHAVE}"
)
MANUAIS=(
  "servico-real|server|0|1|ESTEIRA_SERVICO_REAL=1 dart test -r json -t servico-real"
)

passo() { printf '\033[36m==> %s\033[0m\n' "$1"; }

for c in flutter dart curl; do
  command -v "$c" >/dev/null 2>&1 || { echo "'$c' não está no PATH." >&2; exit 1; }
done

porta_livre() {
  local p
  for _ in $(seq 1 50); do
    p=$(( (RANDOM % 30000) + 20000 ))
    if ! (exec 3<>"/dev/tcp/127.0.0.1/$p") 2>/dev/null; then echo "$p"; return; fi
  done
  echo 18080
}

nova_chave() { od -An -tx1 -N24 /dev/urandom | tr -d ' \n'; }

SERVIDOR_PID=""
parar_servidor() {
  if [ -n "$SERVIDOR_PID" ]; then
    kill "$SERVIDOR_PID" 2>/dev/null
    wait "$SERVIDOR_PID" 2>/dev/null
    SERVIDOR_PID=""
  fi
}
trap parar_servidor EXIT

# Variáveis do servidor de teste (research R3); valem só para o processo dele.
vars_servidor() {
  echo "DATABASE_NAME=coffee_esteira PORT=$1 DEMO_MODE=true DEMO_RESET_KEY=$2 \
RECOMMENDATION_CHANCE=0 PAYMENT_SIMULATION=scenarios PAYMENT_DELAY_MS=0 \
PIX_SETTLE_SECONDS=600 PIX_EXPIRY_SECONDS=8 MAP_PROVIDER=simulated CEP_PROVIDER=simulated \
BCRYPT_COST=4 DELIVERY_SWEEP_SECONDS=3600"
}

subir_servidor() { # pasta porta chave → define URL
  local pasta="$1" porta="$2" chave="$3" vars
  vars="$(vars_servidor "$porta" "$chave")"
  passo "Banco coffee_esteira (cria se faltar, migra)"
  if ! (cd "$RAIZ/server" && env $vars dart run bin/migrate.dart --criar >"$pasta/migrar.log" 2>"$pasta/migrar.err.log"); then
    echo "Não consegui preparar o banco coffee_esteira. Veja $pasta/migrar.err.log." >&2
    return 1
  fi
  passo "Servidor de teste na porta $porta"
  (cd "$RAIZ/server" && exec env $vars dart run bin/server.dart >"$pasta/servidor-de-teste.log" 2>"$pasta/servidor-de-teste.err.log") &
  SERVIDOR_PID=$!
  URL="http://127.0.0.1:$porta/v1"
  for _ in $(seq 1 240); do
    if curl -fs "$URL/health" >/dev/null 2>&1; then
      # FR-003: começa sempre com os dados de demonstração restaurados.
      curl -fs -X POST -H "X-Demo-Key: $chave" "$URL/demo/reset" >/dev/null
      return 0
    fi
    kill -0 "$SERVIDOR_PID" 2>/dev/null || { echo "O servidor de teste parou ao subir. Veja $pasta/servidor-de-teste.err.log." >&2; return 1; }
    sleep 0.5
  done
  echo "O servidor de teste não respondeu em 120 s." >&2
  return 1
}

rodada() { # pasta → código de saída do relatório
  local pasta="$1" chave lista=() precisa=0 linha nome dir serv evt cmd code inicio fim seg arquivo
  mkdir -p "$pasta"
  find "$pasta" -maxdepth 1 -type f -delete
  if [ -z "$ETAPA" ]; then
    lista=("${ETAPAS[@]}")
  else
    for linha in "${ETAPAS[@]}" "${MANUAIS[@]}"; do
      [ "${linha%%|*}" = "$ETAPA" ] && lista+=("$linha")
    done
    [ ${#lista[@]} -eq 0 ] && { echo "Etapa '$ETAPA' não existe." >&2; return 2; }
  fi
  for linha in "${lista[@]}"; do
    IFS='|' read -r _ _ serv _ _ <<<"$linha"
    [ "$serv" = "1" ] && precisa=1
  done
  chave="$(nova_chave)"
  : >"$pasta/etapas.txt"
  URL=""
  if [ "$precisa" = "1" ]; then
    subir_servidor "$pasta" "$(porta_livre)" "$chave" || { parar_servidor; return 1; }
  fi
  for linha in "${lista[@]}"; do
    IFS='|' read -r nome dir serv evt cmd <<<"$linha"
    passo "Etapa $nome"
    cmd="${cmd//\{URL\}/$URL}"
    cmd="${cmd//\{CHAVE\}/$chave}"
    if [ "$evt" = "1" ]; then arquivo="$nome.json"; else arquivo=""; fi
    inicio=$(date +%s.%N 2>/dev/null || date +%s)
    if [ -n "$arquivo" ]; then
      (cd "$RAIZ/$dir" && bash -c "$cmd") >"$pasta/$arquivo" 2>"$pasta/$nome.err.log"
    else
      (cd "$RAIZ/$dir" && bash -c "$cmd") >"$pasta/$nome.log" 2>"$pasta/$nome.err.log"
    fi
    code=$?
    fim=$(date +%s.%N 2>/dev/null || date +%s)
    seg=$(awk "BEGIN { printf \"%.1f\", $fim - $inicio }")
    echo "$nome|$code|$seg|$arquivo" >>"$pasta/etapas.txt"
    echo "    código $code em $seg s"
  done
  parar_servidor
  (cd "$RAIZ" && dart run tool/esteira/report.dart "$pasta")
}

mkdir -p "$SAIDA"
if [ "$REPETIR" -le 1 ]; then
  rodada "$SAIDA"
  exit $?
fi
falhas=0
: >"$SAIDA/repeticoes.txt"
for i in $(seq 1 "$REPETIR"); do
  passo "Rodada $i de $REPETIR"
  rodada "$SAIDA/rodada-$i"; code=$?
  [ "$code" -ne 0 ] && falhas=$((falhas + 1))
  echo "rodada $i|$code" >>"$SAIDA/repeticoes.txt"
done
echo "Rodadas com falha: $falhas de $REPETIR"
[ "$falhas" -eq 0 ]
