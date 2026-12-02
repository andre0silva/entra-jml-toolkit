# Como usar

## Simular um desligamento

```powershell
.\scripts\Invoke-JmlOffboarding.ps1 -UserPrincipalName joao.silva@contoso.com -WhatIf
```

Nada é alterado. A saída mostra o que seria feito, com status `SIMULADO`.

## Executar com confirmação a cada ação

```powershell
.\scripts\Invoke-JmlOffboarding.ps1 -UserPrincipalName joao.silva@contoso.com
```

## Executar vários usuários sem perguntas

```powershell
Import-Csv .\desligados.csv |
    Select-Object -ExpandProperty UPN |
    .\scripts\Invoke-JmlOffboarding.ps1 -Confirm:$false
```

O CSV precisa de uma coluna `UPN`.

## Ler o log

Cada execução grava `logs\offboarding_AAAAMMDD_HHMMSS.csv` com as colunas:

| Coluna | Conteúdo |
| --- | --- |
| Timestamp | Data e hora da ação |
| UPN | Usuário |
| Action | Bloquear login, Revogar sessões ou Remover de grupo |
| Target | Nome do grupo, quando houver |
| Status | OK, SIMULADO, AVISO ou ERRO |
| Detail | Mensagem de erro ou observação |

Exemplo: [examples/saida-exemplo.csv](../examples/saida-exemplo.csv). Guarde o log como evidência de auditoria do desligamento.
