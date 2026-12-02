# Entra JML Toolkit — desligamento seguro no Microsoft Entra ID

Desligue um colaborador no Entra ID em segundos: bloqueia o login, derruba todas as sessões ativas e tira a conta dos grupos, com log em CSV de tudo o que foi feito.

> Conta desabilitada não é conta desligada. Sem revogar as sessões, o token de quem saiu continua válido no Teams, no Outlook e no SharePoint por até horas.

![demo](docs/demo.gif)

## O que o script faz

| Etapa | Ação | Observação |
| --- | --- | --- |
| 1 | Bloqueia o login (`AccountEnabled = false`) | Contas sincronizadas do AD são detectadas e sinalizadas |
| 2 | Revoga sessões e refresh tokens | Derruba o acesso em apps já abertos |
| 3 | Remove de grupos de segurança e Microsoft 365 | Ignora grupos dinâmicos e sincronizados, com aviso |
| — | Gera log CSV | Data, ação, alvo, status e detalhe de cada passo |

Todas as ações pedem confirmação. `-WhatIf` simula sem alterar nada.

## Instalação em 3 passos

```powershell
# 1. Módulo Microsoft Graph
Install-Module Microsoft.Graph -Scope CurrentUser

# 2. Baixe o repositório
git clone https://github.com/andre0silva/entra-jml-toolkit.git
cd entra-jml-toolkit

# 3. Simule antes de executar
.\scripts\Invoke-JmlOffboarding.ps1 -UserPrincipalName joao.silva@contoso.com -WhatIf
```

Pré-requisitos e permissões detalhados: [docs/pre-requisitos.md](docs/pre-requisitos.md). Exemplos de uso: [docs/como-usar.md](docs/como-usar.md).

## Free x Kit JML completo

| Recurso | Free | Completo |
| --- | :---: | :---: |
| Desligamento: bloqueio, sessões e grupos | ✅ | ✅ |
| Log em CSV | ✅ | ✅ |
| Desabilitar e mover a conta no AD local (híbrido) | — | ✅ |
| Remover licenças e redefinir senha | — | ✅ |
| Admissão (cria conta no Entra ou AD, gerente, grupos, licença) | — | ✅ |
| Movimentação (cargo, departamento, gerente, troca de grupos por perfil) | — | ✅ |
| Afastamento e retorno | — | ✅ |
| Processamento em lote a partir do CSV do RH | — | ✅ |
| Execução agendada com autenticação por certificado | — | ✅ |
| Relatório HTML do lote | — | ✅ |
| Runbook operacional + modelo de GMUD | — | ✅ |
| Vídeos de instalação e uso + atualizações por 12 meses | — | ✅ |

**[Conheça o Kit JML completo →](https://andre0silva.github.io/kits/jml/)**

## Sobre o autor

André Ferreira, especialista em infraestrutura e segurança de identidade (IAM) com mais de 15 anos em TI. Em um ambiente de grande porte, a automação de admissão e desligamento levou o provisionamento de 8 dias para 2 minutos.

[LinkedIn](https://www.linkedin.com/in/andreferreira-infrati/) · [Portfólio e guias](https://andre0silva.github.io)

## Licença

MIT. Use, adapte e compartilhe. Teste sempre em homologação antes de produção: o autor não se responsabiliza por alterações feitas no seu ambiente.
