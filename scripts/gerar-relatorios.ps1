<#
.SYNOPSIS
Gera os relatórios mensal e consolidado (HTML) e o relatório mensal em Markdown a partir do frontmatter dos acionamentos.

.DESCRIPTION
O relatório do mês traz três grupos: ENCERRADOS no mês, ABERTOS no mês (ainda sem encerramento) e EM ANDAMENTO
(abertos em meses anteriores). Colunas: acionamento (com link), Jira (link quando há jira_url), solicitante
(acionado_por), responsável, categoria, ambiente, situação e resumo (primeiro parágrafo de "## Resumo" do 01-problema.md).
O Markdown (relatorio-AAAA-MM.md) é o corpo da Issue publicada pelo workflow .github/workflows/relatorio-mensal.yml.

Os arquivos gerados NÃO são versionados (relatorios/ está no .gitignore, exceto README e .gitkeep). Para guardar um
relatório, copie-o conscientemente para fora do repositório ou ajuste o .gitignore com aprovação.

Qualidade dos dados: solicitante e Jira só aparecem nos acionamentos que preenchem acionado_por e jira/jira_url (os
importados no modelo 1 podem não ter; use scripts/reabrir-acionamento.ps1 para completá-los).

.PARAMETER RepoUrl
URL base do repositório (por exemplo https://github.com/sua-org/acionamentos). Com ela, cada acionamento
vira um link; sem ela, aparece só o nome da pasta.

.EXAMPLE
.\scripts\gerar-relatorios.ps1
.\scripts\gerar-relatorios.ps1 -Mes 2026-11 -RepoUrl https://github.com/sua-org/acionamentos
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidatePattern('^\d{4}-\d{2}$')][string]$Mes = (Get-Date -Format 'yyyy-MM'),
    [string]$RootPath,
    [string]$Saida,
    [string]$RepoUrl
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')
if ([string]::IsNullOrWhiteSpace($RootPath)) { $RootPath = Join-Path $script:RepoRoot 'acionamentos' }
if ([string]::IsNullOrWhiteSpace($Saida)) { $Saida = Join-Path $script:RepoRoot 'relatorios' }
if (-not [string]::IsNullOrWhiteSpace($RepoUrl)) { $RepoUrl = $RepoUrl.TrimEnd('/') }
New-Item -ItemType Directory -Path $Saida -Force | Out-Null

function ConvertTo-Html([string]$s) { return [System.Net.WebUtility]::HtmlEncode($s) }
function ConvertTo-CelulaMd([string]$s) { if ([string]::IsNullOrWhiteSpace($s)) { return '—' }; return (($s -replace '\s+', ' ').Replace('|', '\|')).Trim() }
function Get-Pessoa([string]$v) { if ([string]::IsNullOrWhiteSpace($v) -or $v -in '-', 'nao-identificado', 'nao-informado') { return '—' } return $v }

# Primeiro parágrafo da seção "## Resumo", sem markdown, truncado. Placeholders do template viram vazio.
function Get-ResumoDoCaso([string]$Corpo) {
    $m = [regex]::Match($Corpo, '(?ms)^##\s+Resumo\s*\n(.*?)(?=^##\s|\z)')
    if (-not $m.Success) { return '' }
    $texto = [regex]::Replace($m.Groups[1].Value, '(?s)<!--.*?-->', '')
    $paragrafo = (($texto -split '\n\s*\n') | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -First 1)
    if (-not $paragrafo) { return '' }
    $paragrafo = [regex]::Replace($paragrafo, '\[([^\]]+)\]\([^)]*\)', '$1')
    $paragrafo = ($paragrafo -replace '[`*_>#]', '') -replace '\s+', ' '
    $paragrafo = $paragrafo.Trim()
    if ($paragrafo -match '^(Descreva|Resumo da descri|Não identificado|Nao identificado)') { return '' }
    if ($paragrafo.Length -gt 220) { return $paragrafo.Substring(0, 217).TrimEnd() + '…' }
    return $paragrafo
}

$casos = foreach ($d in Get-CasosDeAcionamento $RootPath) {
    $fm = Get-Frontmatter (Join-Path $d.FullName '01-problema.md')
    if (-not $fm.Existe) { continue }
    $g = { param($k) if ($fm.Campos.Contains($k)) { $v = $fm.Campos[$k]; if ($v -is [array]) { $v -join ', ' } else { [string]$v } } else { '-' } }
    $promocao = Get-DecisaoPromocao $d.FullName
    [pscustomobject]@{
        PromocaoDecisao = $promocao.Decisao; PromocaoRegistrada = $promocao.Promovido
        Id = $d.Name; Situacao = (& $g 'situacao'); Jira = (& $g 'jira'); JiraUrl = (& $g 'jira_url'); Categoria = (& $g 'categoria'); Ambiente = (& $g 'ambiente')
        Custo = (& $g 'custo'); Ia = (& $g 'ia'); Abertura = (& $g 'data_abertura'); Encerramento = (& $g 'data_encerramento'); Modelo = (& $g 'modelo')
        Solicitante = (Get-Pessoa (& $g 'acionado_por')); Responsavel = (Get-Pessoa (& $g 'responsavel')); Resumo = (Get-ResumoDoCaso $fm.Corpo)
    }
}
$casos = @($casos)

function Get-JiraTexto($c, [switch]$Md) {
    if (-not (Test-ChaveJira ([string]$c.Jira))) { return '—' }
    $chave = ([string]$c.Jira).ToUpperInvariant()
    if ($Md -and $c.JiraUrl -match '^https?://') { return "[$chave]($($c.JiraUrl))" }
    return $chave
}

function New-Relatorio([string]$Titulo, [object[]]$Linhas) {
    $porSituacao = $Linhas | Group-Object Situacao | ForEach-Object { '{0}: {1}' -f $_.Name, $_.Count }
    $porCategoria = $Linhas | Group-Object Categoria | ForEach-Object { '{0}: {1}' -f $_.Name, $_.Count }
    $comCusto = @($Linhas | Where-Object { $_.Custo -in 'sim', 'a-definir' }).Count
    $comReducao = @($Linhas | Where-Object { $_.Custo -eq 'reducao' }).Count
    $corpo = foreach ($l in $Linhas) {
        $jiraHtml = if (Test-ChaveJira ([string]$l.Jira)) { if ($l.JiraUrl -match '^https?://') { '<a href="{0}">{1}</a>' -f (ConvertTo-Html $l.JiraUrl), (ConvertTo-Html (Get-JiraTexto $l)) } else { ConvertTo-Html (Get-JiraTexto $l) } } else { '—' }
        '<tr><td>{0}</td><td>{1}</td><td>{2}</td><td>{3}</td><td>{4}</td><td>{5}</td><td>{6}</td><td>{7}</td><td>{8}</td><td>{9}</td></tr>' -f (ConvertTo-Html $l.Id), (ConvertTo-Html $l.Situacao), $jiraHtml, (ConvertTo-Html $l.Solicitante), (ConvertTo-Html $l.Responsavel), (ConvertTo-Html $l.Categoria), (ConvertTo-Html $l.Ambiente), (ConvertTo-Html (Get-CustoTexto $l.Custo)), (ConvertTo-Html $l.Abertura), (ConvertTo-Html $(if ($l.Resumo) { $l.Resumo } else { '—' }))
    }
    return @"
<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>$(ConvertTo-Html $Titulo)</title>
<style>body{font-family:system-ui,Segoe UI,Arial,sans-serif;margin:24px;color:#10233f}h1{margin-bottom:4px}table{border-collapse:collapse;width:100%;font-size:.9rem}th,td{border:1px solid #cbd5e1;padding:6px 8px;text-align:left;vertical-align:top}th{background:#eff6ff}.kpi{display:flex;gap:16px;flex-wrap:wrap;margin:12px 0}.kpi div{background:#f8fafc;border:1px solid #cbd5e1;border-radius:8px;padding:8px 14px}@media print{body{margin:8px}}</style></head>
<body><h1>$(ConvertTo-Html $Titulo)</h1><p>Gerado em $(Get-Date -Format 'yyyy-MM-dd') por scripts/gerar-relatorios.ps1. Derivado do frontmatter; não substitui os documentos dos acionamentos.</p>
<div class="kpi"><div><strong>Total</strong><br>$($Linhas.Count)</div><div><strong>Situação</strong><br>$($porSituacao -join ' · ')</div><div><strong>Categoria</strong><br>$($porCategoria -join ' · ')</div><div><strong>Com custo (sim ou a-definir)</strong><br>$comCusto</div><div><strong>Com redução de custo</strong><br>$comReducao</div></div>
<table><thead><tr><th>Acionamento</th><th>Situação</th><th>Jira</th><th>Solicitante</th><th>Responsável</th><th>Categoria</th><th>Ambiente</th><th>Custo</th><th>Abertura</th><th>Resumo</th></tr></thead><tbody>
$($corpo -join "`n")
</tbody></table></body></html>
"@
}

function New-TabelaMd([object[]]$Linhas) {
    $l = [System.Collections.Generic.List[string]]::new()
    $l.Add('| Acionamento | Situação | Jira | Solicitante | Responsável | Categoria | Ambiente | Resumo |')
    $l.Add('|---|---|---|---|---|---|---|---|')
    foreach ($c in $Linhas) {
        $nome = if ($RepoUrl) { "[$($c.Id)]($RepoUrl/tree/main/acionamentos/$($c.Id))" } else { $c.Id }
        $l.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} |' -f $nome, (ConvertTo-CelulaMd $c.Situacao), (Get-JiraTexto $c -Md), (ConvertTo-CelulaMd $c.Solicitante), (ConvertTo-CelulaMd $c.Responsavel), (ConvertTo-CelulaMd $c.Categoria), (ConvertTo-CelulaMd $c.Ambiente), (ConvertTo-CelulaMd $c.Resumo)))
    }
    return ($l -join "`n")
}

function New-RelatorioMd([string]$MesRef, [object[]]$Todos) {
    $enc = @($Todos | Where-Object { $_.Situacao -in 'encerrado', 'descartado' -and $_.Encerramento -like "$MesRef*" } | Sort-Object Encerramento, Id)
    $novos = @($Todos | Where-Object { $_.Abertura -like "$MesRef*" -and $_.Id -notin $enc.Id } | Sort-Object Abertura, Id)
    $andamento = @($Todos | Where-Object { $_.Situacao -eq 'aberto' -and $_.Abertura -match '^\d{4}-\d{2}' -and ([string]$_.Abertura).Substring(0, 7) -lt $MesRef } | Sort-Object Abertura, Id)
    $abertosNoMes = @($Todos | Where-Object { $_.Abertura -like "$MesRef*" }).Count
    $encNoMes = @($Todos | Where-Object { $_.Encerramento -like "$MesRef*" }).Count
    $comCusto = @(@($enc) + @($novos) | Where-Object { $_.Custo -in 'sim', 'a-definir' }).Count
    $comReducao = @(@($enc) + @($novos) | Where-Object { $_.Custo -eq 'reducao' }).Count
    $porCategoria = (@($enc) + @($novos) | Group-Object Categoria | Sort-Object Count -Descending | ForEach-Object { '{0}: {1}' -f $_.Name, $_.Count }) -join ' · '
    $semJira = @(@($enc) + @($novos) | Where-Object { -not (Test-ChaveJira ([string]$_.Jira)) }).Count
    # Acionamentos abertos no mês que já constam como encerrados, mas sem data de encerramento (caso dos importados no modelo 1)
    $encSemData = @($novos | Where-Object { $_.Situacao -in 'encerrado', 'descartado' }).Count
    # Promoção à base-conhecimento pendente: só modelo 2 (os importados, modelo 1, não têm a decisão no 07) e só encerrados.
    $promocaoPendente = @($Todos | Where-Object { $_.Situacao -eq 'encerrado' -and $_.Modelo -eq '2' -and ($_.PromocaoDecisao -eq 'indefinida' -or ($_.PromocaoDecisao -eq 'sim' -and -not $_.PromocaoRegistrada)) } | Sort-Object Encerramento, Id)
    $md = [System.Collections.Generic.List[string]]::new()
    $md.Add("# Relatório mensal de acionamentos $MesRef")
    $md.Add('')
    # Atenção: crase dentro de string com aspas duplas é caractere de escape no PowerShell; use aspas simples para o texto com crases.
    $md.Add('Gerado automaticamente em ' + (Get-Date -Format 'yyyy-MM-dd') + ' a partir do frontmatter e do resumo de cada acionamento (`scripts/gerar-relatorios.ps1`). Não substitui os documentos dos acionamentos.')
    $md.Add('')
    $md.Add('## Resumo do mês')
    $md.Add('')
    $md.Add("- **Abertos no mês:** $abertosNoMes")
    $md.Add("- **Encerrados no mês:** $encNoMes")
    $md.Add("- **Em andamento (abertos em meses anteriores):** $($andamento.Count)")
    if ($encSemData -gt 0) { $md.Add('- **Abertos no mês e já encerrados, sem data de encerramento:** ' + $encSemData + ' (acionamentos importados; a data só passa a existir quando o caso for reaberto e encerrado de novo)') }
    if ($porCategoria) { $md.Add("- **Por categoria (abertos e encerrados no mês):** $porCategoria") }
    $md.Add("- **Com custo (sim ou a-definir):** $comCusto")
    if ($comReducao -gt 0) { $md.Add('- **Com redução de custo (`custo: reducao`):** ' + $comReducao + ' (o valor da economia está no relatório 10 de cada acionamento)') }
    if ($semJira -gt 0) { $md.Add('- **Sem task do Jira informada:** ' + $semJira + ' (preencha `jira` e `acionado_por` no `01-problema.md`)') }
    if ($promocaoPendente.Count -gt 0) { $md.Add('- **Encerrados com promoção à base-conhecimento pendente:** ' + $promocaoPendente.Count + ' (seção ao final)') }
    foreach ($grupo in @(@('Encerrados no mês', $enc), @('Abertos no mês', $novos), @('Em andamento (abertos em meses anteriores)', $andamento))) {
        $md.Add('')
        $md.Add("## $($grupo[0]) ($(@($grupo[1]).Count))")
        $md.Add('')
        if (@($grupo[1]).Count -eq 0) { $md.Add('Nenhum.') } else { $md.Add((New-TabelaMd @($grupo[1]))) }
    }
    $md.Add('')
    $md.Add("## Promoção à base-conhecimento pendente ($($promocaoPendente.Count))")
    $md.Add('')
    $md.Add('Acionamentos do modelo 2 já encerrados em que o `07-retrospectiva.md` não tem a decisão (Sim ou Não) sobre a `base-conhecimento`, ou marca Sim e o `08-retomada.md` não registra `Promovido à base`. A decisão e o PR de promoção são humanos (`docs/promocao-base-conhecimento.md`).')
    $md.Add('')
    if ($promocaoPendente.Count -eq 0) { $md.Add('Nenhum.') }
    else {
        $md.Add('| Acionamento | Jira | Encerramento | Pendência |')
        $md.Add('|---|---|---|---|')
        foreach ($c in $promocaoPendente) {
            $nome = if ($RepoUrl) { "[$($c.Id)]($RepoUrl/tree/main/acionamentos/$($c.Id))" } else { $c.Id }
            $pend = if ($c.PromocaoDecisao -eq 'indefinida') { 'sem decisão no 07' } else { 'marcado Sim, sem registro no 08' }
            $md.Add(('| {0} | {1} | {2} | {3} |' -f $nome, (Get-JiraTexto $c -Md), (ConvertTo-CelulaMd $c.Encerramento), $pend))
        }
    }
    $md.Add('')
    return ($md -join "`n")
}

$doMes = @($casos | Where-Object { $_.Abertura -like "$Mes*" -or $_.Encerramento -like "$Mes*" })
Write-TextoUtf8 (Join-Path $Saida "relatorio-$Mes.html") (New-Relatorio "Acionamentos $Mes" $doMes)
Write-TextoUtf8 (Join-Path $Saida "relatorio-$Mes.md") (New-RelatorioMd $Mes $casos)
Write-TextoUtf8 (Join-Path $Saida 'relatorio-consolidado.html') (New-Relatorio 'Acionamentos - consolidado' $casos)
Write-Output "Gerados em ${Saida}: relatorio-$Mes.html e relatorio-$Mes.md ($($doMes.Count) acionamentos no mês) e relatorio-consolidado.html ($($casos.Count))."
