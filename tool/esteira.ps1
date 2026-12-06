# Esteira de testes do Coffee Shop (spec 009, onda 9).
#
# Uso (na raiz do repositório):
#   ./tool/esteira.ps1                     # tudo
#   ./tool/esteira.ps1 -Etapa e2e          # só uma etapa (veja a lista em $Etapas)
#   ./tool/esteira.ps1 -Repetir 10         # repete a esteira (SC-003)
#   ./tool/esteira.ps1 -Etapa servico-real # mapa e CEP de verdade, só à mão (009 A-2)
# Se a política de execução bloquear: powershell -ExecutionPolicy Bypass -File tool/esteira.ps1
#
# O que faz: confere o ambiente, cria e migra o banco próprio `coffee_esteira` (nunca o de
# demonstração), gera uma chave de reset só para esta rodada, sobe o servidor de teste numa porta
# livre com os sorteios fixos (research R3), roda as etapas em ordem e escreve o relatório em
# build/esteira/relatorio.md e .json. Sai com 0 só se tudo passou.
#
# Segredos: este script NUNCA lê o server/.env. Quem lê é o próprio servidor (e os testes de
# integração), como já fazem hoje (research R6).

param(
  [string]$Etapa = '',
  [int]$Repetir = 1
)

$ErrorActionPreference = 'Stop'
$Raiz = Split-Path -Parent $PSScriptRoot
$Saida = Join-Path $Raiz 'build\esteira'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# nome, pasta, comando, formato dos eventos (json|nenhum), precisa do servidor
$Etapas = @(
  @{ Nome = 'analise';       Pasta = '.';                       Cmd = 'flutter analyze --no-pub && cd server && dart analyze && cd ..\packages\api_contract && dart analyze'; Eventos = $false; Servidor = $false },
  @{ Nome = 'design_system'; Pasta = 'packages\design_system';  Cmd = 'flutter test --no-pub --machine'; Eventos = $true; Servidor = $false },
  @{ Nome = 'core';          Pasta = 'packages\core';           Cmd = 'flutter test --no-pub --machine'; Eventos = $true; Servidor = $false },
  @{ Nome = 'api_contract';  Pasta = 'packages\api_contract';   Cmd = 'dart test -r json'; Eventos = $true; Servidor = $false },
  @{ Nome = 'servidor';      Pasta = 'server';                  Cmd = 'dart test -r json -x portao -x servico-real'; Eventos = $true; Servidor = $false },
  @{ Nome = 'maliciosos';    Pasta = 'server';                  Cmd = 'dart test -r json test/integration/malicious_text_test.dart'; Eventos = $true; Servidor = $false },
  @{ Nome = 'acesso';        Pasta = 'server';                  Cmd = 'dart test -r json test/integration/access_denied_test.dart'; Eventos = $true; Servidor = $false },
  @{ Nome = 'contrato_http'; Pasta = 'packages\core';           Cmd = 'flutter test --no-pub --machine test/contract/server_contract_test.dart --dart-define=CONTRACT_BASE_URL={URL} --dart-define=CONTRACT_DEMO_KEY={CHAVE}'; Eventos = $true; Servidor = $true },
  @{ Nome = 'app';           Pasta = '.';                       Cmd = 'flutter test --no-pub --machine --exclude-tags e2e'; Eventos = $true; Servidor = $false },
  @{ Nome = 'e2e';           Pasta = '.';                       Cmd = 'flutter test --no-pub --machine --tags e2e --concurrency=1 --dart-define=ESTEIRA_API_URL={URL} --dart-define=ESTEIRA_RESET_KEY={CHAVE}'; Eventos = $true; Servidor = $true }
)
$Manuais = @(
  @{ Nome = 'servico-real';  Pasta = 'server';                  Cmd = 'set ESTEIRA_SERVICO_REAL=1&& dart test -r json -t servico-real'; Eventos = $true; Servidor = $false }
)

function Write-Passo([string]$Texto) { Write-Host "==> $Texto" -ForegroundColor Cyan }

function Test-Ambiente {
  foreach ($c in 'flutter', 'dart') {
    if (-not (Get-Command $c -ErrorAction SilentlyContinue)) {
      throw "'$c' não está no PATH. Veja /ambiente-dev verificar."
    }
  }
}

function Get-PortaLivre {
  $l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
  $l.Start(); $p = $l.LocalEndpoint.Port; $l.Stop(); return $p
}

function New-Chave {
  $bytes = New-Object byte[] 24
  [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
  return ([BitConverter]::ToString($bytes) -replace '-', '').ToLower()
}

# Roda um comando pelo cmd.exe, que grava a saída em bytes, sem trocar a codificação.
function Invoke-Cmd([string]$Pasta, [string]$Cmd, [string]$Out, [string]$Err) {
  $dir = (Resolve-Path (Join-Path $Raiz $Pasta)).Path
  # Os parênteses fazem o redirecionamento valer para a corrente inteira (`a && b`); sem eles, só o
  # último comando ia para o arquivo, e a saída dos outros se misturava ao código de saída.
  & cmd.exe /d /c "cd /d `"$dir`" && ( $Cmd ) 1>`"$Out`" 2>`"$Err`"" | Out-Host
  return $LASTEXITCODE
}

# Variáveis do servidor de teste (research R3). Valem só para o processo do servidor.
function Get-VarsServidor([int]$Porta, [string]$Chave) {
  return [ordered]@{
    DATABASE_NAME = 'coffee_esteira'; PORT = "$Porta"; DEMO_MODE = 'true'; DEMO_RESET_KEY = $Chave
    RECOMMENDATION_CHANCE = '0'; PAYMENT_SIMULATION = 'scenarios'; PAYMENT_DELAY_MS = '0'
    PIX_SETTLE_SECONDS = '600'; PIX_EXPIRY_SECONDS = '8'
    MAP_PROVIDER = 'simulated'; CEP_PROVIDER = 'simulated'; BCRYPT_COST = '4'
    DELIVERY_SWEEP_SECONDS = '3600'
  }
}

function Start-Servidor([string]$Pasta, [int]$Porta, [string]$Chave) {
  $vars = Get-VarsServidor $Porta $Chave
  $antes = @{}
  foreach ($k in $vars.Keys) { $antes[$k] = [Environment]::GetEnvironmentVariable($k, 'Process'); [Environment]::SetEnvironmentVariable($k, $vars[$k], 'Process') }
  try {
    Write-Passo 'Banco coffee_esteira (cria se faltar, migra)'
    $code = Invoke-Cmd 'server' 'dart run bin/migrate.dart --criar' (Join-Path $Pasta 'migrar.log') (Join-Path $Pasta 'migrar.err.log')
    if ($code -ne 0) { throw "Não consegui preparar o banco coffee_esteira. Veja $Pasta\migrar.err.log (o Postgres está ligado?)." }
    Write-Passo "Servidor de teste na porta $Porta"
    $p = Start-Process -FilePath 'cmd.exe' -ArgumentList '/d', '/c', "dart run bin/server.dart 1>`"$(Join-Path $Pasta 'servidor-de-teste.log')`" 2>`"$(Join-Path $Pasta 'servidor-de-teste.err.log')`"" `
      -WorkingDirectory (Join-Path $Raiz 'server') -WindowStyle Hidden -PassThru
  } finally {
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $antes[$k], 'Process') }
  }
  $url = "http://127.0.0.1:$Porta/v1"
  $limite = (Get-Date).AddSeconds(120)
  while ((Get-Date) -lt $limite) {
    try { $r = Invoke-WebRequest -Uri "$url/health" -UseBasicParsing -TimeoutSec 2; if ($r.StatusCode -eq 200) { break } } catch { Start-Sleep -Milliseconds 500 }
    if ($p.HasExited) { throw "O servidor de teste parou ao subir. Veja $Pasta\servidor-de-teste.err.log." }
  }
  if ((Get-Date) -ge $limite) { Stop-Servidor $p; throw 'O servidor de teste não respondeu em 120 s.' }
  # FR-003: começa sempre com os dados de demonstração restaurados.
  Invoke-WebRequest -Uri "$url/demo/reset" -Method Post -Headers @{ 'X-Demo-Key' = $Chave } -UseBasicParsing | Out-Null
  return @{ Processo = $p; Url = $url }
}

function Stop-Servidor($Processo) {
  if ($null -eq $Processo) { return }
  # Derruba o cmd.exe e o dart que ele abriu (árvore inteira).
  & taskkill.exe /PID $Processo.Id /T /F 2>$null | Out-Null
}

function Invoke-Rodada([string]$Pasta) {
  New-Item -ItemType Directory -Force $Pasta | Out-Null
  Get-ChildItem $Pasta -File | Remove-Item -Force
  $lista = if ($Etapa -eq '') { $Etapas } else { @($Etapas + $Manuais | Where-Object { $_.Nome -eq $Etapa }) }
  if ($lista.Count -eq 0) { throw "Etapa '$Etapa' não existe. Etapas: $((($Etapas + $Manuais) | ForEach-Object { $_.Nome }) -join ', ')." }

  $servidor = $null
  $chave = New-Chave
  $registro = Join-Path $Pasta 'etapas.txt'
  New-Item -ItemType File -Force $registro | Out-Null
  try {
    if ($lista | Where-Object { $_.Servidor }) { $servidor = Start-Servidor $Pasta (Get-PortaLivre) $chave }
    foreach ($e in $lista) {
      Write-Passo "Etapa $($e.Nome)"
      $cmd = $e.Cmd
      if ($servidor) { $cmd = $cmd.Replace('{URL}', $servidor.Url).Replace('{CHAVE}', $chave) }
      $eventos = if ($e.Eventos) { "$($e.Nome).json" } else { '' }
      $out = Join-Path $Pasta $(if ($e.Eventos) { $eventos } else { "$($e.Nome).log" })
      $err = Join-Path $Pasta "$($e.Nome).err.log"
      $relogio = [System.Diagnostics.Stopwatch]::StartNew()
      $code = Invoke-Cmd $e.Pasta $cmd $out $err
      $relogio.Stop()
      $seg = [Math]::Round($relogio.Elapsed.TotalSeconds, 1).ToString([System.Globalization.CultureInfo]::InvariantCulture)
      Add-Content -Path $registro -Value "$($e.Nome)|$code|$seg|$eventos" -Encoding ascii
      $cor = if ($code -eq 0) { 'Green' } else { 'Red' }
      Write-Host "    código $code em $seg s" -ForegroundColor $cor
    }
  } finally {
    if ($servidor) { Stop-Servidor $servidor.Processo }
  }
  Push-Location $Raiz
  try {
    & dart run tool/esteira/report.dart $Pasta | Out-Host
    return $LASTEXITCODE
  } finally { Pop-Location }
}

Test-Ambiente
New-Item -ItemType Directory -Force $Saida | Out-Null
if ($Repetir -le 1) {
  $final = Invoke-Rodada $Saida
} else {
  $falhas = 0
  # Começa limpo: sem as rodadas de uma execução anterior (como o esteira.sh).
  Set-Content -Path (Join-Path $Saida 'repeticoes.txt') -Value $null -Encoding ascii
  Get-ChildItem $Saida -Directory -Filter 'rodada-*' | Where-Object { [int]($_.Name -replace '\D') -gt $Repetir } |
    Remove-Item -Recurse -Force
  for ($i = 1; $i -le $Repetir; $i++) {
    Write-Passo "Rodada $i de $Repetir"
    $code = Invoke-Rodada (Join-Path $Saida "rodada-$i")
    if ($code -ne 0) { $falhas++ }
    Add-Content -Path (Join-Path $Saida 'repeticoes.txt') -Value "rodada $i|$code" -Encoding ascii
  }
  Write-Host "Rodadas com falha: $falhas de $Repetir" -ForegroundColor $(if ($falhas -eq 0) { 'Green' } else { 'Red' })
  $final = if ($falhas -eq 0) { 0 } else { 1 }
}
exit $final
