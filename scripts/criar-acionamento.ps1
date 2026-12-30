<#
.SYNOPSIS
Cria um acionamento no modelo canônico 01-11, em acionamentos/AAAA-MM-DD_<topico>_<jira>/.

.DESCRIPTION
-Topico: ambiente, tópico do Jira ou assunto livre.
-Jira: chave da task principal (ex.: OPS-101).
Os parâmetros antigos -Repo e -Problema continuam aceitos como alias de -Topico e -Jira.
O script não executa nenhuma ação em AWS, Azure, GCP nem no Jira. Funciona a partir de qualquer
pasta, porque resolve os caminhos pelo próprio local.

.EXAMPLE
.\scripts\criar-acionamento.ps1 -Topico "ops-100" -Jira "OPS-101" -Ia codex
#>
#Requires -Version 7.0
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory = $true)][Alias('Repo')][ValidateNotNullOrEmpty()][string]$Topico,
    [Parameter(Mandatory = $true)][Alias('Problema')][ValidateNotNullOrEmpty()][string]$Jira,
    [string[]]$JiraRelacionados = @(),
    [ValidateSet('incidente', 'investigacao', 'mudanca', 'auditoria', 'finops', 'migracao', 'pipeline', 'outro')][string]$Categoria = 'outro',
    [ValidateSet('dev', 'qa', 'sandbox', 'stg', 'prd', 'multi', 'n/a')][string]$Ambiente = 'n/a',
    [string[]]$Ia = @('nao-identificada'),
    [ValidateSet('nao', 'sim', 'a-definir', 'reducao')][string]$Custo = 'a-definir',
    [string]$AcionadoPor = 'nao-identificado',
    [string]$Responsavel = 'nao-identificado',
    [string]$JiraUrl,
    [ValidatePattern('^\d{4}-\d{2}-\d{2}$')][string]$Data = (Get-Date -Format 'yyyy-MM-dd'),
    [string]$RootPath
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

if ($MyInvocation.Line -match '(?i)\s-(Repo|Problema)\b') {
    Write-Warning "-Repo e -Problema estão descontinuados: use -Topico e -Jira."
}
if (-not (Test-ChaveJira $Jira)) { throw "-Jira precisa ser uma chave do Jira (ex.: OPS-101). Recebido: '$Jira'." }
foreach ($rel in $JiraRelacionados) { if (-not (Test-ChaveJira $rel)) { throw "Chave relacionada inválida: '$rel'." } }
# Um exemplo copiado sem trocar os valores (ex.: <solicitante>) iria para o frontmatter e para o nome da pasta.
Assert-SemPlaceholder 'Topico' $Topico
Assert-SemPlaceholder 'AcionadoPor' $AcionadoPor
Assert-SemPlaceholder 'Responsavel' $Responsavel
Assert-SemPlaceholder 'JiraUrl' $JiraUrl
Assert-SemPlaceholder 'Ia' $Ia

$templatesRoot = Join-Path $script:RepoRoot 'templates'
if ([string]::IsNullOrWhiteSpace($RootPath)) { $RootPath = Join-Path $script:RepoRoot 'acionamentos' }
if ([string]::IsNullOrWhiteSpace($JiraUrl)) {
    $base = $env:DEVOPS_JIRA_BASE_URL
    $JiraUrl = if ([string]::IsNullOrWhiteSpace($base)) { 'nao-informada' } else { ($base.TrimEnd('/') + '/browse/' + $Jira.ToUpperInvariant()) }
}

$topicoSlug = Convert-ToSlug $Topico
$jiraSlug = Convert-ToSlug $Jira
if ([string]::IsNullOrWhiteSpace($topicoSlug) -or [string]::IsNullOrWhiteSpace($jiraSlug)) { throw 'Topico e Jira precisam produzir slugs válidos.' }
if ("$topicoSlug$jiraSlug" -match '\d{12}') { throw 'O nome do acionamento não pode conter ID de conta (12 dígitos).' }

$id = "${Data}_${topicoSlug}_${jiraSlug}"
$destino = Join-Path $RootPath $id
if (Test-Path -LiteralPath $destino) { throw "Acionamento já existe: $destino" }

$arquivos = @('01-problema.md', '02-contexto.md', '03-evidencias.md', '04-analise.md', '05-correcao-sugerida.md', '06-validacao.md',
    '07-retrospectiva.md', '08-retomada.md', '09-relatorio-inicio-fim.html', '10-relatorio-custos.html', '11-relatorio-gerencial.html')
$ausentes = @($arquivos | Where-Object { -not (Test-Path -LiteralPath (Join-Path $templatesRoot $_) -PathType Leaf) })
if ($ausentes.Count) { throw "Templates ausentes: $($ausentes -join ', ')" }

$iaLista = @($Ia | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ })
$semCusto = $Custo -eq 'nao'
$tokens = New-TokensDeAcionamento @{
    Id = $id; TopicoSlug = $topicoSlug; Jira = $Jira; JiraSlug = $jiraSlug; JiraUrl = $JiraUrl; JiraRelacionados = $JiraRelacionados
    AcionadoPor = $AcionadoPor; Responsavel = $Responsavel; Categoria = $Categoria; Ambiente = $Ambiente
    IaLista = $iaLista; Custo = $Custo; Data = $Data; ResumoStatus = 'Acionamento iniciado.'
}

if ($PSCmdlet.ShouldProcess($destino, "Criar acionamento $id com $($arquivos.Count) arquivos")) {
    New-Item -ItemType Directory -Path $destino -Force | Out-Null
    foreach ($sub in 'anexos', 'anexos/evidencias', 'anexos/aprovacao', 'anexos/trabalho') {
        $p = Join-Path $destino $sub
        New-Item -ItemType Directory -Path $p -Force | Out-Null
        if ($sub -ne 'anexos' -and $sub -ne 'anexos/trabalho') { Write-TextoUtf8 (Join-Path $p '.gitkeep') '' }
    }
    Write-TextoUtf8 (Join-Path $destino 'anexos/.gitkeep') ''
    foreach ($arquivo in $arquivos) {
        $texto = Read-TextoUtf8 (Join-Path $templatesRoot $arquivo)
        $texto = Replace-Tokens $texto $tokens
        if ($semCusto) { $texto = $texto.Replace('[[PREENCHER]]', 'Não aplicável') }
        Write-TextoUtf8 (Join-Path $destino $arquivo) $texto
    }
    Write-Host "Acionamento criado: $destino"
    Write-Host "Arquivos: $($arquivos.Count)/11 | Jira: $($tokens.JIRA) | IA: $($tokens.IA) | custo: $Custo"
    Write-Host 'Próximo passo: preencher 01 e 02 a partir do Jira e rodar scripts/validate-acionamentos.ps1 -CasePath <pasta>.'
}
