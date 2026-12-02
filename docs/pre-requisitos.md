# Pré-requisitos

## Ambiente

- PowerShell 7.2 ou superior (Windows, Linux ou macOS)
- Módulo Microsoft.Graph 2.x: `Install-Module Microsoft.Graph -Scope CurrentUser`

## Permissões no Microsoft Graph

| Permissão | Para quê |
| --- | --- |
| `User.ReadWrite.All` | Ler o usuário e bloquear o login |
| `User.RevokeSessions.All` | Revogar sessões e refresh tokens |
| `GroupMember.ReadWrite.All` | Remover a conta dos grupos |

### Uso interativo (delegado)

O script chama `Connect-MgGraph` com esses escopos se você ainda não estiver conectado. A conta precisa de um papel que permita a operação, por exemplo **User Administrator** (usuários sem papel administrativo privilegiado) ou **Privileged Authentication Administrator** (para administradores).

### Uso sem interação (aplicativo)

1. Crie um App Registration no Entra ID.
2. Em **API permissions**, adicione as três permissões acima como **Application** e conceda consentimento de administrador.
3. Use certificado, não segredo:

```powershell
Connect-MgGraph -ClientId '<app-id>' -TenantId '<tenant-id>' -CertificateThumbprint '<thumbprint>' -NoWelcome
.\scripts\Invoke-JmlOffboarding.ps1 -UserPrincipalName joao.silva@contoso.com -Confirm:$false
```

## Limitações conhecidas

- **Contas sincronizadas do AD (Entra Connect):** o bloqueio de login precisa ser feito no AD local. O script revoga as sessões e avisa.
- **Grupos dinâmicos:** não aceitam remoção manual; a conta sai quando os atributos mudam.
- **Grupos sincronizados do AD:** a remoção precisa ser feita no AD local.
- **Licenças, caixa de correio e OneDrive:** fora do escopo da versão free.
