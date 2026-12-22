# Solicita o CNPJ e remove pontos, barras ou traços automaticamente
$cnpjInput = Read-Host "Digite o CNPJ que deseja procurar (apenas números ou formatado)"
$cnpj = $cnpjInput -replace '[^\d]', ''

if ([string]::IsNullOrWhiteSpace($cnpj)) {
    Write-Warning "Nenhum CNPJ válido foi informado."
    exit
}

Write-Host "`nBuscando certificados para o CNPJ: $cnpj...`n" -ForegroundColor Cyan

# Guarda os resultados em uma lista
$resultados = @()

# 1. Verifica na Máquina Local (LocalMachine\My)
$resultados += Get-ChildItem -Path Cert:\LocalMachine\My -ErrorAction SilentlyContinue | Where-Object { $_.Subject -match $cnpj } | ForEach-Object {
    [PSCustomObject]@{
        Local       = "Máquina Local (Todos os Usuários)"
        Certificado = $_.Subject
        Validade    = $_.NotAfter
        Thumbprint  = $_.Thumbprint
    }
}

# 2. Varre todas as pastas de perfis em C:\Users
Get-ChildItem -Path "C:\Users" -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    $usuario = $_.Name
    $certPath = "$($_.FullName)\AppData\Roaming\Microsoft\SystemCertificates\My\Certificates"
    
    if (Test-Path $certPath) {
        Get-ChildItem -Path $certPath -Force -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($_.FullName)
                if ($cert.Subject -match $cnpj) {
                    $resultados += [PSCustomObject]@{
                        Local       = "Usuário: $usuario"
                        Certificado = $cert.Subject
                        Validade    = $cert.NotAfter
                        Thumbprint  = $cert.Thumbprint
                    }
                }
            } catch {}
        }
    }
}

# Exibe o resultado formatado em tabela ou avisa caso não encontre nada
if ($resultados.Count -gt 0) {
    $resultados | Format-Table -AutoSize
} else {
    Write-Host "Nenhum certificado encontrado para o CNPJ $cnpj." -ForegroundColor Yellow
}
