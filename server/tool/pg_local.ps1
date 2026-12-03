# Postgres portátil para o servidor do Coffee Shop (Windows, sem administrador).
#
# Uso (dentro de server/):
#   powershell -ExecutionPolicy Bypass -File tool/pg_local.ps1 init|start|stop|status
#
# Binários: %USERPROFILE%\tools\pgsql (zip oficial do PostgreSQL 16+, sem instalador).
# Dados:    %USERPROFILE%\tools\pgdata  · Log: %USERPROFILE%\tools\pg.log
# Usuário, senha, porta e nomes dos bancos vêm de server/.env (copie de .env.example).
# Este script NÃO baixa nada: se os binários faltarem, ele só avisa.

param(
  [Parameter(Position = 0)]
  [ValidateSet('init', 'start', 'stop', 'status')]
  [string]$Action = 'status'
)

$ErrorActionPreference = 'Stop'

$Tools = Join-Path $env:USERPROFILE 'tools'
$PgHome = if ($env:PG_HOME) { $env:PG_HOME } else { Join-Path $Tools 'pgsql' }
$PgBin = Join-Path $PgHome 'bin'
$Data = if ($env:PG_DATA) { $env:PG_DATA } else { Join-Path $Tools 'pgdata' }
$Log = Join-Path $Tools 'pg.log'
$ServerDir = Split-Path -Parent $PSScriptRoot

function Fail([string]$Message) {
  Write-Host "ERRO: $Message" -ForegroundColor Red
  exit 1
}

function Read-Env {
  $file = Join-Path $ServerDir '.env'
  if (-not (Test-Path $file)) {
    Fail "server/.env não existe. Copie server/.env.example para server/.env e troque DATABASE_PASSWORD."
  }
  $values = @{}
  foreach ($line in Get-Content $file -Encoding UTF8) {
    $t = $line.Trim()
    if ($t -eq '' -or $t.StartsWith('#') -or -not $t.Contains('=')) { continue }
    $i = $t.IndexOf('=')
    $values[$t.Substring(0, $i).Trim()] = $t.Substring($i + 1).Trim().Trim('"')
  }
  return $values
}

function Get-Setting($envValues, [string]$Name, [string]$Default) {
  if ($envValues.ContainsKey($Name) -and $envValues[$Name] -ne '') { return $envValues[$Name] }
  return $Default
}

foreach ($p in @($PgHome, $Data, $Log)) {
  if ($p.Contains(' ')) { Fail "o caminho '$p' tem espaço; o Postgres portátil falha com espaço no caminho. Use PG_HOME/PG_DATA sem espaço." }
}

$PgCtl = Join-Path $PgBin 'pg_ctl.exe'
if (-not (Test-Path $PgCtl)) {
  Fail "binários do Postgres não encontrados em $PgBin. Baixe o zip oficial 'PostgreSQL ... binaries' (EnterpriseDB) e extraia em $Tools (fica $PgHome). Veja o README, seção Servidor de demonstração."
}

$cfg = Read-Env
$Port = Get-Setting $cfg 'DATABASE_PORT' '5432'
$User = Get-Setting $cfg 'DATABASE_USER' 'coffee'
$Password = Get-Setting $cfg 'DATABASE_PASSWORD' ''
$DbName = Get-Setting $cfg 'DATABASE_NAME' 'coffee_shop'

function Test-Running {
  & $PgCtl -D $Data status *> $null
  return $LASTEXITCODE -eq 0
}

function Start-Pg {
  if (Test-Running) { Write-Host "Postgres já está rodando (porta $Port)."; return }
  # Start-Process sem pipe: com "| Out-Null" o postgres herda a saída e o script nunca termina.
  $proc = Start-Process -FilePath $PgCtl -ArgumentList @('-D', $Data, '-l', $Log, '-o', "`"-p $Port`"", '-w', 'start') `
    -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $Tools 'pg_ctl.out')
  $proc.WaitForExit()
  # No PowerShell 5.1 o ExitCode do Start-Process pode vir vazio: confere pelo status.
  if (-not (Test-Running)) {
    Write-Host "O Postgres não subiu. Últimas linhas de ${Log}:" -ForegroundColor Red
    if (Test-Path $Log) { Get-Content $Log -Tail 20 }
    exit 1
  }
  Write-Host "Postgres rodando na porta $Port (dados em $Data, log em $Log)."
}

function New-Database([string]$Name) {
  $env:PGPASSWORD = $Password
  $exists = & (Join-Path $PgBin 'psql.exe') -h localhost -p $Port -U $User -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = '$Name'"
  if ($exists -eq '1') { Write-Host "Banco $Name já existe."; return }
  & (Join-Path $PgBin 'createdb.exe') -h localhost -p $Port -U $User -E UTF8 $Name
  if ($LASTEXITCODE -ne 0) { Fail "não consegui criar o banco $Name." }
  Write-Host "Banco $Name criado."
}

switch ($Action) {
  'init' {
    if ($Password -eq '' -or $Password -eq 'troque-esta-senha') {
      Fail "defina DATABASE_PASSWORD em server/.env (não use o valor do exemplo)."
    }
    if (Test-Path (Join-Path $Data 'PG_VERSION')) {
      Write-Host "Pasta de dados já inicializada em $Data."
    } else {
      $pwFile = [System.IO.Path]::GetTempFileName()
      try {
        [System.IO.File]::WriteAllText($pwFile, $Password)
        & (Join-Path $PgBin 'initdb.exe') -D $Data -U $User -A scram-sha-256 -E UTF8 --locale=C "--pwfile=$pwFile" | Out-Null
        if ($LASTEXITCODE -ne 0) { Fail "initdb falhou." }
      } finally {
        Remove-Item $pwFile -Force -ErrorAction SilentlyContinue
      }
      Write-Host "Pasta de dados criada em $Data (UTF-8, usuário $User)."
    }
    Start-Pg
    New-Database $DbName
    New-Database 'coffee_test'
    Write-Host "Pronto. O Postgres ficou rodando; pare com: tool/pg_local.ps1 stop"
  }
  'start' { Start-Pg }
  'stop' {
    if (-not (Test-Running)) { Write-Host 'Postgres já está parado.'; break }
    & $PgCtl -D $Data stop -m fast | Out-Null
    Write-Host 'Postgres parado.'
  }
  'status' {
    if (Test-Running) { Write-Host "Postgres rodando (porta $Port, dados em $Data)." }
    else { Write-Host "Postgres parado (dados em $Data)." }
  }
}
