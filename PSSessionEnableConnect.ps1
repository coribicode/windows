# --- 1. SOLICITA IP, USUARIO E SENHA COM CONFIRMACAO ---
$ip   = Read-Host "Digite o IP da maquina remota (ex: 192.168.0.20)"
$user = Read-Host "Digite o Usuario (ex: DOMAIN\Domain_admin_user)"

do {
    $secPass1 = Read-Host "Digite a Senha" -AsSecureString
    $secPass2 = Read-Host "Confirme a Senha" -AsSecureString

    $bstr1 = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secPass1)
    $bstr2 = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secPass2)
    $plain1 = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr1)
    $plain2 = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr2)

    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr1)
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr2)

    if ($plain1 -ne $plain2 -or [string]::IsNullOrEmpty($plain1)) {
        Write-Host "As senhas nao conferem ou estao em branco. Tente novamente.`n" -ForegroundColor Red
    }
} while ($plain1 -ne $plain2 -or [string]::IsNullOrEmpty($plain1))

# --- 2. BAIXA E EXTRAI O PSTOOLS (APENAS SE AINDA NAO EXISTIR) ---
$url     = "https://sysinternals.com"
$zipPath = "$env:TEMP\PSTools.zip"
$destDir = "C:\PSTools"
$psexec  = "$destDir\PsExec64.exe"

if (-not (Test-Path $psexec)) {
    Write-Host "Baixando e extraindo PSTools em $destDir..." -ForegroundColor Cyan
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing
    Expand-Archive -Path $zipPath -DestinationPath $destDir -Force
    Remove-Item -Path $zipPath -Force
}

# --- 3. EXECUTA A ATIVACAO REMOTA DO WINRM ---
Write-Host "Habilitando RpcSs e WinRM em $ip..." -ForegroundColor Yellow

$cmd = 'Set-Service -Name RpcSs -StartupType Automatic; Set-Service -Name WinRM -StartupType Automatic; Start-Service -Name RpcSs,WinRM; Enable-PSRemoting -SkipNetworkProfileCheck -Force'

& $psexec -accepteula "\\$ip" -u $user -p $plain1 -h -s powershell.exe -Command $cmd

# Limpa a senha em texto plano da memoria
Remove-Variable plain1, plain2 -ErrorAction SilentlyContinue

# --- 4. LIBERA O IP NO TRUSTEDHOSTS DO SERVIDOR LOCAL ---
Set-Service -Name WinRM -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service -Name WinRM -ErrorAction SilentlyContinue

$trusted = (Get-Item WSMan:\localhost\Client\TrustedHosts).Value
if ($trusted -ne "*" -and $trusted -notmatch [regex]::Escape($ip)) {
    Set-Item WSMan:\localhost\Client\TrustedHosts -Value $ip -Concatenate -Force
}

# --- 5. CONECTA DIRETAMENTE NA MAQUINA REMOTA ---
Write-Host "Conectando em $ip..." -ForegroundColor Green
$cred = New-Object System.Management.Automation.PSCredential ($user, $secPass1)

Enter-PSSession -ComputerName $ip -Credential $cred
