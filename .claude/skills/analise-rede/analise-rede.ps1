# Análise da rede para o Coffee Shop (Mobile II) — só leitura, sem administrador.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File analise-rede.ps1 [-Porta 8080] [-Escutar 0]
#   -Escutar N : abre um ouvinte TCP temporário na porta por N segundos para um colega testar a
#                entrada com: Test-NetConnection <IP> -Port <Porta>  (0 = não abre)
param([int]$Porta = 8080, [int]$Escutar = 0)
$ErrorActionPreference = 'SilentlyContinue'

Write-Output "== 1. Adaptador e endereço =="
Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway } | ForEach-Object {
  "{0} | IP {1}/{2} | gateway {3} | DNS {4}" -f $_.InterfaceAlias, $_.IPv4Address.IPAddress,
    $_.IPv4Address.PrefixLength, $_.IPv4DefaultGateway.NextHop, ($_.DNSServer.ServerAddresses -join ',')
}
Write-Output "== 2. Perfil de rede (Domain = rede gerenciada pela instituição) =="
Get-NetConnectionProfile | ForEach-Object { "{0} | {1} | {2}" -f $_.InterfaceAlias, $_.NetworkCategory, $_.IPv4Connectivity }

Write-Output "== 3. Proxy =="
(netsh winhttp show proxy) -join ' '
$p = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
"usuário: ativo=$($p.ProxyEnable) servidor=$($p.ProxyServer) pac=$($p.AutoConfigURL)"

Write-Output "== 4. Firewall e permissão =="
Get-NetFirewallProfile | ForEach-Object { "{0}: ativo={1} entrada={2}" -f $_.Name, $_.Enabled, $_.DefaultInboundAction }
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
"administrador: $admin"
$regra = Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True | Get-NetFirewallPortFilter | Where-Object { $_.LocalPort -eq "$Porta" }
"regra de entrada liberando a porta ${Porta}: $(if ($regra) { 'sim' } else { 'não' })"

Write-Output "== 5. Saída para os serviços do projeto =="
$alvos = @(
  @('github.com', 443, 'Git/GitHub'),
  @('storage.googleapis.com', 443, 'Flutter SDK (zip)'),
  @('pub.dev', 443, 'pacotes Dart'),
  @('get.enterprisedb.com', 443, 'Postgres (zip)'),
  @('api.anthropic.com', 443, 'Claude'),
  @('dl.google.com', 443, 'Android SDK'),
  @('region1.v2.argotunnel.com', 7844, 'Cloudflare Tunnel'),
  @('region1.v2.argotunnel.com', 443, 'Cloudflare Tunnel (443)'),
  @('connect.ngrok-agent.com', 443, 'ngrok'),
  @('registry-1.docker.io', 443, 'Docker Hub'),
  @('viacep.com.br', 443, 'CEP (spec 014)'),
  @('tile.openstreetmap.org', 443, 'mapa (spec 008)')
)
foreach ($t in $alvos) {
  $c = New-Object Net.Sockets.TcpClient
  $sw = [Diagnostics.Stopwatch]::StartNew()
  try { $ok = $c.ConnectAsync($t[0], $t[1]).Wait(4000) } catch { $ok = $false }
  $sw.Stop(); $c.Close()
  "{0,-6} {1,-28} {2,-5} {3} ({4} ms)" -f $(if ($ok) { 'OK' } else { 'FALHA' }), $t[0], $t[1], $t[2], $sw.ElapsedMilliseconds
}
try {
  $r = [Net.HttpWebRequest]::Create('https://pub.dev'); $r.Timeout = 6000
  $resp = $r.GetResponse()
  "HTTPS pub.dev: $([int]$resp.StatusCode); emissor do certificado: $($r.ServicePoint.Certificate.Issuer)"
  $resp.Close()
} catch { "HTTPS pub.dev: erro $($_.Exception.Message)" }

Write-Output "== 6. Porta local $Porta =="
$uso = Get-NetTCPConnection -LocalPort $Porta -State Listen
"em uso: $(if ($uso) { "sim (PID $($uso.OwningProcess))" } else { 'não' })"
try { $l = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Any, $Porta); $l.Start(); 'escutar em 0.0.0.0: OK'; $l.Stop() }
catch { "escutar em 0.0.0.0: falhou ($($_.Exception.Message))" }
"vizinhos visíveis na rede (ARP): $((Get-NetNeighbor -AddressFamily IPv4 -State Reachable,Stale | Measure-Object).Count)"

if ($Escutar -gt 0) {
  $ip = (Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway } | Select-Object -First 1).IPv4Address.IPAddress
  Write-Output "== 7. Teste de entrada: escutando em ${ip}:$Porta por $Escutar s =="
  "Peça ao colega (mesma rede): Test-NetConnection $ip -Port $Porta"
  $l = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Any, $Porta); $l.Start()
  $fim = (Get-Date).AddSeconds($Escutar); $recebeu = 0
  while ((Get-Date) -lt $fim) {
    if ($l.Pending()) { $c = $l.AcceptTcpClient(); $recebeu++; "conexão recebida de $($c.Client.RemoteEndPoint)"; $c.Close() }
    Start-Sleep -Milliseconds 200
  }
  $l.Stop()
  "conexões recebidas: $recebeu $(if ($recebeu -eq 0) { '(entrada bloqueada pelo firewall ou isolamento da rede)' } else { '(entrada liberada)' })"
}
