<#
.SYNOPSIS
    Desligamento básico de usuário no Microsoft Entra ID (versão free do Kit JML).

.DESCRIPTION
    Executa as três ações mínimas de um desligamento seguro:
      1. Bloqueia o login da conta (AccountEnabled = false)
      2. Revoga todas as sessões e refresh tokens ativos
      3. Remove a conta dos grupos de segurança e Microsoft 365 atribuídos

    Contas sincronizadas do AD local (Entra Connect) não podem ser desabilitadas
    pela nuvem: o script detecta isso, revoga as sessões e avisa que a conta
    precisa ser desabilitada no AD. A versão completa do kit faz isso automaticamente.

    Por segurança, o script pede confirmação antes de cada ação. Use -WhatIf
    para simular sem alterar nada, ou -Confirm:$false para rodar sem perguntas.

.PARAMETER UserPrincipalName
    UPN do usuário a ser desligado. Aceita vários valores ou pipeline.

.PARAMETER LogPath
    Pasta onde o CSV de log será gravado. Padrão: .\logs

.EXAMPLE
    .\Invoke-JmlOffboarding.ps1 -UserPrincipalName joao.silva@contoso.com -WhatIf

.EXAMPLE
    Import-Csv .\desligados.csv | Select-Object -ExpandProperty UPN |
        .\Invoke-JmlOffboarding.ps1 -Confirm:$false

.NOTES
    Requer: módulo Microsoft.Graph (Users, Groups, Users.Actions)
    Permissões: User.ReadWrite.All, GroupMember.ReadWrite.All, User.RevokeSessions.All
    Autor: André Ferreira — https://andre0silva.github.io
    Licença: MIT
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
    [Alias('UPN')]
    [string[]] $UserPrincipalName,

    [string] $LogPath = (Join-Path $PSScriptRoot '..\logs')
)

begin {
    $ErrorActionPreference = 'Stop'

    $requiredScopes = @('User.ReadWrite.All', 'GroupMember.ReadWrite.All', 'User.RevokeSessions.All')
    $context = Get-MgContext
    if (-not $context) {
        Connect-MgGraph -Scopes $requiredScopes -NoWelcome
    }
    elseif ($context.AuthType -eq 'Delegated') {
        $missing = $requiredScopes | Where-Object { $_ -notin $context.Scopes }
        if ($missing) { throw "Sessão Graph sem os escopos: $($missing -join ', '). Rode Connect-MgGraph -Scopes $($requiredScopes -join ',')" }
    }

    if (-not (Test-Path $LogPath)) { New-Item -ItemType Directory -Path $LogPath -Force | Out-Null }
    $logFile = Join-Path $LogPath ("offboarding_{0:yyyyMMdd_HHmmss}.csv" -f (Get-Date))
    $results = [System.Collections.Generic.List[object]]::new()

    function Write-JmlLog {
        param($Upn, $Action, $Target, $Status, $Detail)
        $entry = [pscustomobject]@{
            Timestamp = (Get-Date).ToString('s')
            UPN       = $Upn
            Action    = $Action
            Target    = $Target
            Status    = $Status
            Detail    = $Detail
        }
        $results.Add($entry)
        $color = switch ($Status) { 'OK' { 'Green' } 'SIMULADO' { 'Cyan' } 'AVISO' { 'Yellow' } default { 'Red' } }
        Write-Host ("[{0}] {1} | {2} {3} {4}" -f $Status, $Upn, $Action, $Target, $Detail) -ForegroundColor $color
    }
}

process {
    foreach ($upn in $UserPrincipalName) {
        try {
            $user = Get-MgUser -UserId $upn -Property Id, DisplayName, AccountEnabled, OnPremisesSyncEnabled
        }
        catch {
            Write-JmlLog $upn 'Localizar usuário' '' 'ERRO' $_.Exception.Message
            continue
        }

        # 1. Bloquear login
        if ($user.OnPremisesSyncEnabled) {
            Write-JmlLog $upn 'Bloquear login' '' 'AVISO' 'Conta sincronizada do AD: desabilite no AD local (a versão completa do kit faz isso)'
        }
        elseif (-not $user.AccountEnabled) {
            Write-JmlLog $upn 'Bloquear login' '' 'OK' 'Conta já estava bloqueada'
        }
        elseif ($PSCmdlet.ShouldProcess($upn, 'Bloquear login')) {
            try {
                Update-MgUser -UserId $user.Id -AccountEnabled:$false
                Write-JmlLog $upn 'Bloquear login' '' 'OK' ''
            }
            catch { Write-JmlLog $upn 'Bloquear login' '' 'ERRO' $_.Exception.Message }
        }
        else { Write-JmlLog $upn 'Bloquear login' '' 'SIMULADO' '' }

        # 2. Revogar sessões
        if ($PSCmdlet.ShouldProcess($upn, 'Revogar sessões')) {
            try {
                Revoke-MgUserSignInSession -UserId $user.Id | Out-Null
                Write-JmlLog $upn 'Revogar sessões' '' 'OK' ''
            }
            catch { Write-JmlLog $upn 'Revogar sessões' '' 'ERRO' $_.Exception.Message }
        }
        else { Write-JmlLog $upn 'Revogar sessões' '' 'SIMULADO' '' }

        # 3. Remover de grupos (ignora grupos dinâmicos e sincronizados do AD)
        $groups = Get-MgUserMemberOf -UserId $user.Id -All |
            Where-Object { $_.AdditionalProperties['@odata.type'] -eq '#microsoft.graph.group' }

        foreach ($g in $groups) {
            $name = $g.AdditionalProperties['displayName']
            $types = @($g.AdditionalProperties['groupTypes'])
            if ($types -contains 'DynamicMembership') {
                Write-JmlLog $upn 'Remover de grupo' $name 'AVISO' 'Grupo dinâmico: sai sozinho quando os atributos mudarem'
                continue
            }
            if ($g.AdditionalProperties['onPremisesSyncEnabled']) {
                Write-JmlLog $upn 'Remover de grupo' $name 'AVISO' 'Grupo sincronizado do AD: remova no AD local'
                continue
            }
            if ($PSCmdlet.ShouldProcess("$upn em $name", 'Remover de grupo')) {
                try {
                    Remove-MgGroupMemberByRef -GroupId $g.Id -DirectoryObjectId $user.Id
                    Write-JmlLog $upn 'Remover de grupo' $name 'OK' ''
                }
                catch { Write-JmlLog $upn 'Remover de grupo' $name 'ERRO' $_.Exception.Message }
            }
            else { Write-JmlLog $upn 'Remover de grupo' $name 'SIMULADO' '' }
        }
    }
}

end {
    $results | Export-Csv -Path $logFile -NoTypeInformation -Encoding UTF8
    Write-Host "`nLog gravado em: $logFile"
    Write-Host 'Precisa de admissão, movimentação, afastamento, licenças, AD local e relatórios? Veja o Kit JML completo: https://andre0silva.github.io/kits/jml/' -ForegroundColor Magenta
}
