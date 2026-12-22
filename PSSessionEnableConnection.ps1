# --- CONFIGURAÇÕES ---
$ip      = "192.168.XXX.XXX"
$user    = "DOMAIN\user_admin_domain"
$pass    = "password_admin_domain"

$url     = "https://sysinternals.com"
$zipPath = "$env:TEMP\PSTools.zip"
$destDir = "C:\PSTools"
$psexec  = "$destDir\PsExec64.exe"

# --- 1. BAIXA E EXTRAI O PSTOOLS (APENAS SE AINDA NÃO EXISTIR) ---
if (-not (Test-Path $psexec)) {
    Write-Host "Baixando e extraindo PSTools em $destDir..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing
    Expand-Archive -Path $zipPath -DestinationPath $destDir -Force
    Remove-Item -Path $zipPath -Force
}

# --- 2. EXECUTA A ATIVAÇÃO REMOTA DO WINRM (SEM CONFLITO DE ASPAS) ---
Write-Host "Habilitando RpcSs e WinRM em $ip..." -ForegroundColor Yellow

$cmd = 'Set-Service -Name RpcSs -StartupType Automatic; Set-Service -Name WinRM -StartupType Automatic; Start-Service -Name RpcSs,WinRM; Enable-PSRemoting -SkipNetworkProfileCheck -Force'

& $psexec -accepteula "\\$ip" -u $user -p $pass -h -s powershell.exe -Command $cmd

# --- 3. LIBERA O IP NO TRUSTEDHOSTS DO SERVIDOR LOCAL (SE NÃO ESTIVER COM '*') ---
Set-Service -Name WinRM -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service -Name WinRM -ErrorAction SilentlyContinue

$trusted = (Get-Item WSMan:\localhost\Client\TrustedHosts).Value
if ($trusted -ne "*" -and $trusted -notmatch [regex]::Escape($ip)) {
    Set-Item WSMan:\localhost\Client\TrustedHosts -Value $ip -Concatenate -Force
}

# --- 4. CONECTA DIRETAMENTE NA MÁQUINA REMOTA ---
Write-Host "Conectando em $ip..." -ForegroundColor Green
$secPass = ConvertTo-SecureString $pass -AsPlainText -Force
$cred    = New-Object System.Management.Automation.PSCredential ($user, $secPass)

Enter-PSSession -ComputerName $ip -Credential $cred
