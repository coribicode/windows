# Descobre atraves do nome de usuario qual foi a ultima máquina que o usuário logou
& {
    $usuario = (Read-Host "Digite o nome do usuário (ex: nabuco.donosor)").Trim()

    if ([string]::IsNullOrWhiteSpace($usuario)) {
        Write-Warning "Nenhum usuário foi informado."
    } else {
        $xpath = "*[System[(EventID=4624)] and EventData[Data[@Name='TargetUserName']='$usuario']]"

        $evento = Get-WinEvent -LogName 'Security' -FilterXPath $xpath -MaxEvents 1 -ErrorAction SilentlyContinue |
            Select-Object TimeCreated,
                @{N='Usuario';E={$_.Properties[5].Value}},
                @{N='TipoLogon';E={$_.Properties[8].Value}},
                @{N='Maquina';E={$_.Properties[11].Value}},
                @{N='IP';E={$_.Properties[18].Value}}

        if ($evento) {
            $evento | Format-Table -AutoSize
        } else {
            Write-Host "`nNenhum evento de logon (4624) encontrado para o usuário '$usuario'." -ForegroundColor Yellow
        }
    }
}
