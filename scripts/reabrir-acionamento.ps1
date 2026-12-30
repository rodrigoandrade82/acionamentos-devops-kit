<#
.SYNOPSIS
Reabre um acionamento encerrado ou descartado e, se for do modelo 1 (importado), promove-o ao modelo 2.

.DESCRIPTION
Pensado para casos antigos que precisam ser revistos (por exemplo, para documentar a task no Jira).
- Exige -Motivo (registrado no 08) e uma chave Jira válida: -Jira, ou a que o caso já tiver.
- Muda situacao para aberto, limpa data_encerramento e acrescenta data_reabertura.
- Modelo 1 -> 2: cria os arquivos 08 a 11 que faltarem a partir de templates/, renomeia
  04-analise-ia.md para 04-analise.md (e ajusta os links), completa o frontmatter e troca modelo para 2.
  Arquivos existentes nunca são sobrescritos.
- Modelo 2 encerrado: ENCERRAMENTO_APROVADO volta para NAO no 08 e no 09 e STATUS_INTERNO para IN_PROGRESS.
  O FINAL_STATUS anterior é mantido como histórico até o novo encerramento.
- Registra a reabertura no 08 (seção Reabertura e linha no Registro de IA).
- Não restaura anexos da quarentena, não toca no Jira, não faz commit nem push.
Simulação com -WhatIf. O resultado deve ser validado com validate-acionamentos.ps1.

.EXAMPLE
.\scripts\reabrir-acionamento.ps1 -Caso 2026-08-16_custos_volumes-sem-uso -Jira FIN-120 -Motivo "Documentar a economia no Jira" -Ia claude -WhatIf
.\scripts\reabrir-acionamento.ps1 -Caso 2026-08-16_custos_volumes-sem-uso -Jira FIN-120 -Motivo "Documentar a economia no Jira" -Ia claude
#>
#Requires -Version 7.0
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory = $true)][string]$Caso,
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Motivo,
    [string]$Jira,
    [string[]]$JiraRelacionados = @(),
    [string]$JiraUrl,
    [string[]]$Ia = @(),
    [ValidateSet('nao', 'sim', 'a-definir', 'reducao')][string]$Custo,
    [string]$AcionadoPor,
    [string]$Responsavel,
    [string]$MotivoRetencao,
    [ValidatePattern('^\d{4}-\d{2}-\d{2}$')][string]$Data = (Get-Date -Format 'yyyy-MM-dd'),
    [string]$RootPath
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

# Um exemplo copiado sem trocar os valores (ex.: <solicitante>) iria para o frontmatter do caso.
Assert-SemPlaceholder 'AcionadoPor' $AcionadoPor
Assert-SemPlaceholder 'Responsavel' $Responsavel
Assert-SemPlaceholder 'JiraUrl' $JiraUrl
Assert-SemPlaceholder 'Ia' $Ia

if ([string]::IsNullOrWhiteSpace($RootPath)) { $RootPath = Join-Path $script:RepoRoot 'acionamentos' }
$dir = if (Test-Path -LiteralPath $Caso -PathType Container) { (Resolve-Path -LiteralPath $Caso).Path } else { Join-Path $RootPath $Caso }
if (-not (Test-Path -LiteralPath $dir -PathType Container)) { throw "Acionamento não encontrado: $Caso" }
$id = Split-Path -Leaf $dir
$p01 = Join-Path $dir '01-problema.md'
$fm = Get-Frontmatter $p01
if (-not $fm.Existe) { throw "01-problema.md sem frontmatter em $id" }
$c = $fm.Campos
$get = { param($k, $padrao) if ($c.Contains($k) -and -not [string]::IsNullOrWhiteSpace([string]$c[$k])) { $c[$k] } else { $padrao } }

$modelo = [string](& $get 'modelo' '')
$situacao = [string](& $get 'situacao' '')
if ($modelo -notin '1', '2') { throw "modelo inválido no frontmatter ('$modelo')." }
if ($situacao -eq 'aberto' -and $modelo -eq '2') { throw "O acionamento já está aberto e no modelo 2. Nada a fazer." }
if (@(Find-Segredos $Motivo).Count -or @(Find-Segredos $MotivoRetencao).Count) { throw 'O motivo parece conter um segredo; reescreva sem valores sensíveis.' }
# Jira
$jiraAtual = [string](& $get 'jira' '')
$jiraAtualValido = Test-ChaveJira $jiraAtual
if ($Jira) { if (-not (Test-ChaveJira $Jira)) { throw "-Jira inválido: '$Jira'." } }
elseif (-not $jiraAtualValido) { throw "O caso tem jira '$jiraAtual'. Informe a task com -Jira (ex.: FIN-120)." }
$jiraNovo = if ($Jira) { $Jira.ToUpperInvariant() } else { $jiraAtual.ToUpperInvariant() }
foreach ($rel in $JiraRelacionados) { if (-not (Test-ChaveJira $rel)) { throw "Chave relacionada inválida: '$rel'." } }
$relacionados = [System.Collections.Generic.List[string]]::new()
foreach ($k in @(@(& $get 'jira_relacionados' @()) + $JiraRelacionados + $(if ($jiraAtualValido) { @($jiraAtual) } else { @() }))) {
    $k = ([string]$k).ToUpperInvariant()
    if ($k -and $k -ne $jiraNovo -and -not $relacionados.Contains($k) -and (Test-ChaveJira $k)) { $relacionados.Add($k) }
}
$jiraMudou = $jiraAtualValido -and $jiraNovo -ne $jiraAtual.ToUpperInvariant()
if ([string]::IsNullOrWhiteSpace($JiraUrl)) {
    $urlAtual = [string](& $get 'jira_url' 'nao-informada')
    $base = $env:DEVOPS_JIRA_BASE_URL
    $JiraUrl = if (($urlAtual -eq 'nao-informada' -or $jiraMudou -or $urlAtual -match 'nao-aplicavel') -and -not [string]::IsNullOrWhiteSpace($base)) { $base.TrimEnd('/') + '/browse/' + $jiraNovo }
    elseif ($jiraMudou -or $urlAtual -match 'nao-aplicavel') { 'nao-informada' } else { $urlAtual }
}

# Demais campos
$iaFinal = [System.Collections.Generic.List[string]]::new()
foreach ($i in @(@(& $get 'ia' @()) + @($Ia | ForEach-Object { $_.Trim().ToLowerInvariant() }))) { $i = ([string]$i).Trim(); if ($i -and -not $iaFinal.Contains($i)) { $iaFinal.Add($i) } }
if ($iaFinal.Count -gt 1) { [void]$iaFinal.Remove('nao-identificada') }
if ($iaFinal.Count -eq 0) { $iaFinal.Add('nao-identificada') }
$custoAtual = [string](& $get 'custo' '')
$custoFinal = if ($PSBoundParameters.ContainsKey('Custo')) { $Custo } elseif ($custoAtual -in 'nao', 'sim', 'a-definir', 'reducao') { $custoAtual } else { 'a-definir' }
$topico = [string](& $get 'topico' (($id -split '_')[1]))
$categoria = [string](& $get 'categoria' 'outro')
$ambiente = [string](& $get 'ambiente' 'n/a')
$resp = if ($Responsavel) { $Responsavel } else { [string](& $get 'responsavel' 'nao-identificado') }
$acionadoPor = if ($AcionadoPor) { $AcionadoPor } else { [string](& $get 'acionado_por' 'nao-identificado') }
$retencao = [string](& $get 'retencao' 'normal')
$jiraSlug = Convert-ToSlug $jiraNovo

# Plano
$templatesRoot = Join-Path $script:RepoRoot 'templates'
$criar = [System.Collections.Generic.List[string]]::new()
$renomear04 = $false
if ($modelo -eq '1') {
    $presentes = @(Get-ChildItem -LiteralPath $dir -File -Force | ForEach-Object { $_.Name.ToLowerInvariant() })
    foreach ($f in '08-retomada.md', '09-relatorio-inicio-fim.html', '10-relatorio-custos.html', '11-relatorio-gerencial.html') { if ($presentes -notcontains $f) { $criar.Add($f) } }
    if ($presentes -notcontains '04-analise.md') {
        if ($presentes -contains '04-analise-ia.md') { $renomear04 = $true } else { $criar.Add('04-analise.md') }
    }
    foreach ($f in $criar) { if (-not (Test-Path -LiteralPath (Join-Path $templatesRoot $f) -PathType Leaf)) { throw "Template ausente: $f" } }
}
Write-Output "Caso: $id | situacao: $situacao -> aberto | modelo: $modelo -> 2 | jira: $jiraNovo | custo: $custoFinal | ia: $($iaFinal -join ', ')"
if ($criar.Count) { Write-Output "  criar a partir de templates/: $($criar -join ', ')" }
if ($renomear04) { Write-Output '  renomear 04-analise-ia.md para 04-analise.md (links do caso e de outros casos serão ajustados)' }
if ($relacionados.Count) { Write-Output "  jira_relacionados: $($relacionados -join ', ')" }
Write-Output '  registrar a reabertura no 08 (seção Reabertura e Registro de IA)'
if ($retencao -eq 'estendida' -and -not $MotivoRetencao) { Write-Warning "retencao: estendida exige o motivo no 08 ('Motivo da retenção estendida'); informe -MotivoRetencao ou preencha à mão." }

if (-not $PSCmdlet.ShouldProcess($dir, "Reabrir acionamento $id")) { return }

# 1) arquivos novos
$tokens = New-TokensDeAcionamento @{
    Id = $id; TopicoSlug = (Convert-ToSlug $topico); Jira = $jiraNovo; JiraSlug = $jiraSlug; JiraUrl = $JiraUrl; JiraRelacionados = @($relacionados)
    AcionadoPor = $acionadoPor; Responsavel = $resp; Categoria = $categoria; Ambiente = $ambiente
    IaLista = @($iaFinal); Custo = $custoFinal; Data = $Data; ResumoStatus = 'Acionamento reaberto.'
}
foreach ($f in $criar) {
    $texto = Replace-Tokens (Read-TextoUtf8 (Join-Path $templatesRoot $f)) $tokens
    if ($custoFinal -eq 'nao') { $texto = $texto.Replace('[[PREENCHER]]', 'Não aplicável') }
    Write-TextoUtf8 (Join-Path $dir $f) $texto
}
foreach ($sub in 'anexos/evidencias', 'anexos/aprovacao', 'anexos/trabalho') { New-Item -ItemType Directory -Path (Join-Path $dir $sub) -Force | Out-Null }

# 2) 04-analise-ia.md -> 04-analise.md
if ($renomear04) {
    Move-Item -LiteralPath (Join-Path $dir '04-analise-ia.md') -Destination (Join-Path $dir '04-analise.md')
    foreach ($d in Get-ChildItem -LiteralPath $dir -File -Recurse -Force | Where-Object { $_.Extension -in '.md', '.html' }) {
        $t = Read-TextoUtf8 $d.FullName
        if ($t.Contains('04-analise-ia.md')) { Write-TextoUtf8 $d.FullName $t.Replace('04-analise-ia.md', '04-analise.md') }
    }
    $raizCasos = Split-Path -Parent $dir
    foreach ($d in Get-ChildItem -LiteralPath $raizCasos -File -Recurse -Force | Where-Object { $_.Extension -in '.md', '.html' -and $_.FullName -notlike "$dir*" }) {
        $t = Read-TextoUtf8 $d.FullName
        if ($t.Contains("$id/04-analise-ia.md")) { Write-TextoUtf8 $d.FullName $t.Replace("$id/04-analise-ia.md", "$id/04-analise.md") }
    }
}

# 3) 08 e 09
$p08 = Join-Path $dir '08-retomada.md'
$t08 = Read-TextoUtf8 $p08
$t08 = [regex]::Replace($t08, '(?m)(ENCERRAMENTO_APROVADO:\s*)SIM', '${1}NAO')
if ($criar -contains '08-retomada.md') { $t08 = $t08.Replace('| bootstrap do acionamento | 01 a 11 |', '| reabertura: promoção ao modelo 2 | 04, 08 a 11 |') }
elseif ($t08 -match '(?s)## Registro de IA.*?\|---\|---\|---\|---\|---\|\n') {
    $linhaIa = "| $Data | $($iaFinal[0]) | não identificado | reabertura do acionamento | 01, 08 |`n"
    $t08 = [regex]::Replace($t08, '(?s)(## Registro de IA.*?\|---\|---\|---\|---\|---\|\n)', { param($m) $m.Groups[1].Value + $linhaIa }, 1)
}
if ($retencao -eq 'estendida' -and $MotivoRetencao) {
    $t08 = [regex]::Replace($t08, '(?m)^(- Motivo da retenção estendida[^\n]*?:)[^\n]*$', { param($m) "$($m.Groups[1].Value) $MotivoRetencao" })
}
$secao = @"

## Reabertura

- Data: $Data
- Motivo: $Motivo
- Situação anterior: $situacao (modelo $modelo)
- Task Jira: $jiraNovo$(if ($jiraMudou) { " (anterior: $jiraAtual, agora em jira_relacionados)" })
- IA: $($iaFinal -join ', ')
- Anexos enviados à quarentena no encerramento anterior não foram restaurados; se ainda dentro de 30 dias, consulte ``quarentena-acionamentos\$id\`` (manifesto.csv).
"@
Write-TextoUtf8 $p08 ($t08.TrimEnd("`n") + "`n" + $secao + "`n")

$p09 = Join-Path $dir '09-relatorio-inicio-fim.html'
if (Test-Path -LiteralPath $p09) {
    $t09 = Read-TextoUtf8 $p09
    $t09 = [regex]::Replace($t09, '(?m)(ENCERRAMENTO_APROVADO:\s*)SIM', '${1}NAO')
    $t09 = [regex]::Replace($t09, '(?m)^(\s*STATUS_INTERNO\s*:\s*).*$', '${1}IN_PROGRESS')
    Write-TextoUtf8 $p09 $t09
}

# 4) frontmatter do 01 (por último: só muda o estado se o resto deu certo)
Set-CampoFrontmatter $p01 'modelo' '2'
Set-CampoFrontmatter $p01 'situacao' 'aberto'
Set-CampoFrontmatter $p01 'jira' $jiraNovo
Set-CampoFrontmatter $p01 'jira_url' $JiraUrl
Set-CampoFrontmatter $p01 'jira_relacionados' (ConvertTo-ListaInline @($relacionados))
Set-CampoFrontmatter $p01 'acionado_por' $acionadoPor
Set-CampoFrontmatter $p01 'responsavel' $resp
Set-CampoFrontmatter $p01 'ia' (ConvertTo-ListaInline @($iaFinal))
Set-CampoFrontmatter $p01 'custo' $custoFinal
if (-not $c.Contains('aprovacoes')) { Set-CampoFrontmatter $p01 'aprovacoes' '[]' }
if (-not $c.Contains('monitoramento')) { Set-CampoFrontmatter $p01 'monitoramento' 'nao' }
Set-CampoFrontmatter $p01 'retencao' $retencao
Set-CampoFrontmatter $p01 'data_encerramento' ''
Set-CampoFrontmatter $p01 'data_reabertura' $Data

Write-Output "Reaberto: $dir"
Write-Output 'Próximos passos: revisar 01 e 08, preencher o Jira na IA (só leitura) e rodar scripts/validate-acionamentos.ps1 -CasePath <pasta>.'
