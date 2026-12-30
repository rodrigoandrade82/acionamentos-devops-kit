<#
.SYNOPSIS
Configura o Git deste clone para usar os hooks versionados em .githooks (pre-push).

.DESCRIPTION
Executa apenas `git config core.hooksPath .githooks` neste repositório. O hook roda os mesmos detectores do CI;
pode ser contornado com `git push --no-verify`, por isso o CI no PR continua sendo a segunda camada.

.EXAMPLE
.\scripts\instalar-hooks.ps1
.\scripts\instalar-hooks.ps1 -Verificar
#>
#Requires -Version 7.0
[CmdletBinding()]
param([switch]$Verificar)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

$null = & git -C $script:RepoRoot rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -ne 0) { Write-Output 'Este diretório ainda não é um repositório Git; nada a configurar.'; exit 0 }
$atual = (& git -C $script:RepoRoot config --get core.hooksPath)
if ($Verificar) { Write-Output ("core.hooksPath = '{0}' (esperado: .githooks)" -f $atual); if ($atual -eq '.githooks') { exit 0 } else { exit 1 } }
& git -C $script:RepoRoot config core.hooksPath .githooks
if (-not $IsWindows) { & chmod +x (Join-Path $script:RepoRoot '.githooks/pre-push') }
Write-Output 'core.hooksPath = .githooks. O pre-push agora roda higiene e validador antes de cada push.'
