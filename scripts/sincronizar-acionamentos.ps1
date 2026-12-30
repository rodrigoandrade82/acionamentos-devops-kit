<#
.SYNOPSIS
Sincronização Humana: valida os acionamentos, regenera acionamentos/INDEX.md e prepara o envio por PR.

.DESCRIPTION
Por padrão é uma simulação: valida, mostra se o INDEX.md mudaria e lista os casos novos ou alterados.
Com -Aplicar, grava o INDEX.md. Não faz commit, push, nem altera o Jira. Nunca escreve em main.
A conferência do status com o Jira é manual ou feita pela IA com o conector (o script só lista o que conferir).

.EXAMPLE
.\scripts\sincronizar-acionamentos.ps1
.\scripts\sincronizar-acionamentos.ps1 -Aplicar
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$RootPath,
    [switch]$Aplicar
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')
if ([string]::IsNullOrWhiteSpace($RootPath)) { $RootPath = Join-Path $script:RepoRoot 'acionamentos' }

Write-Output '== 1. Validação'
$validacao = & (Join-Path $PSScriptRoot 'validate-acionamentos.ps1') -RootPath $RootPath -SummaryOnly
$validacao | ForEach-Object { Write-Output "  $_" }
$invalido = $LASTEXITCODE -ne 0

Write-Output '== 2. INDEX.md'
$indicePath = Join-Path $RootPath 'INDEX.md'
$novo = New-TextoDoIndice $RootPath
$atual = if (Test-Path -LiteralPath $indicePath) { Read-TextoUtf8 $indicePath } else { '' }
if ($novo -eq $atual) { Write-Output '  INDEX.md já está atualizado.' }
elseif ($Aplicar) { Write-TextoUtf8 $indicePath $novo; Write-Output '  INDEX.md atualizado.' }
else { Write-Output '  INDEX.md mudaria (use -Aplicar para gravar).' }

Write-Output '== 3. Conferência com o Jira (manual ou pela IA)'
$abertos = @(Get-CasosDeAcionamento $RootPath | ForEach-Object {
        $fm = Get-Frontmatter (Join-Path $_.FullName '01-problema.md')
        if ($fm.Existe -and $fm.Campos['situacao'] -eq 'aberto' -and $fm.Campos['jira'] -and $fm.Campos['jira'] -ne 'nao-aplicavel') { $fm.Campos['jira'] }
    })
Write-Output ("  Acionamentos abertos com chave Jira para conferir o status: {0} {1}" -f $abertos.Count, ($abertos -join ', '))

Write-Output '== 4. Preparação do PR (somente informativo)'
$null = & git -C $script:RepoRoot rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -eq 0) {
    $mudancas = @(& git -C $script:RepoRoot status --short -- acionamentos)
    Write-Output ("  Alterações em acionamentos/: {0}" -f $mudancas.Count)
    $mudancas | Select-Object -First 20 | ForEach-Object { Write-Output "    $_" }
    Write-Output '  Sugestão (não executada): git switch -c docs/<assunto> ; git add <caminhos revisados> ; git commit ; git push -u origin docs/<assunto> ; abrir PR para main.'
}
else { Write-Output '  Este diretório ainda não é um repositório Git.' }

if ($invalido) { exit 1 }
exit 0
