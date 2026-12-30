<#
.SYNOPSIS
Confere os pré-requisitos locais. Não cria nem altera nada.

.EXAMPLE
.\scripts\doctor.ps1
#>
#Requires -Version 7.0
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

$linhas = [System.Collections.Generic.List[object]]::new()
function Add-Checagem([string]$Nome, [string]$Estado, [string]$Detalhe) { $linhas.Add([pscustomobject]@{ Estado = $Estado; Nome = $Nome; Detalhe = $Detalhe }) }

Add-Checagem 'PowerShell 7+' $(if ($PSVersionTable.PSVersion.Major -ge 7) { 'OK' } else { 'ERRO' }) "versão $($PSVersionTable.PSVersion)"
$git = Get-Command git -ErrorAction SilentlyContinue
Add-Checagem 'git' $(if ($git) { 'OK' } else { 'ERRO' }) $(if ($git) { (& git --version) } else { 'não encontrado' })

foreach ($d in 'acionamentos', 'templates', 'scripts', 'docs', 'base-conhecimento') {
    Add-Checagem "pasta $d/" $(if (Test-Path -LiteralPath (Join-Path $script:RepoRoot $d) -PathType Container) { 'OK' } else { 'AVISO' }) ''
}
foreach ($t in '01-problema.md', '04-analise.md', '08-retomada.md', '09-relatorio-inicio-fim.html', '10-relatorio-custos.html', '11-relatorio-gerencial.html') {
    Add-Checagem "template $t" $(if (Test-Path -LiteralPath (Join-Path $script:RepoRoot "templates/$t")) { 'OK' } else { 'ERRO' }) ''
}

$null = & git -C $script:RepoRoot rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -eq 0) {
    $hp = (& git -C $script:RepoRoot config --get core.hooksPath)
    Add-Checagem 'hooks do Git' $(if ($hp -eq '.githooks') { 'OK' } else { 'AVISO' }) $(if ($hp -eq '.githooks') { 'core.hooksPath=.githooks' } else { 'rode scripts/instalar-hooks.ps1' })
}
else { Add-Checagem 'repositório Git' 'AVISO' 'este diretório ainda não é um repositório Git' }

$q = Get-CaminhoQuarentena
Add-Checagem 'quarentena fora do repo' $(if (Test-CaminhoDentroDoRepo $q) { 'ERRO' } else { 'OK' }) $q
Add-Checagem 'pasta de quarentena existe' $(if (Test-Path -LiteralPath $q) { 'OK' } else { 'AVISO' }) 'criada pelo encerrar-acionamento.ps1 quando necessário'
Add-Checagem 'DEVOPS_JIRA_BASE_URL' $(if ($env:DEVOPS_JIRA_BASE_URL) { 'OK' } else { 'AVISO' }) 'opcional: monta jira_url automaticamente'

foreach ($s in Get-ChildItem (Join-Path $script:RepoRoot 'scripts') -Recurse -Filter *.ps1) {
    $e = $null; [System.Management.Automation.Language.Parser]::ParseFile($s.FullName, [ref]$null, [ref]$e) | Out-Null
    if ($e.Count) { Add-Checagem "sintaxe $($s.Name)" 'ERRO' $e[0].Message }
}

$linhas | ForEach-Object { Write-Output ('{0,-6} {1,-34} {2}' -f $_.Estado, $_.Nome, $_.Detalhe) }
$erros = @($linhas | Where-Object { $_.Estado -eq 'ERRO' }).Count
Write-Output ("RESUMO: erros={0} avisos={1}" -f $erros, @($linhas | Where-Object { $_.Estado -eq 'AVISO' }).Count)
if ($erros) { exit 1 }
exit 0
