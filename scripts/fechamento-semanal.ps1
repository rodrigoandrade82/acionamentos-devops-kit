<#
.SYNOPSIS
Fechamento semanal: detecta trabalho em andamento no worktree da semana e gera o checklist de revisão de sexta-feira.

.DESCRIPTION
Somente leitura. Localiza o worktree da branch semanal (docs/atualizacao-semanal-AAAA-wNN, semana ISO atual por padrão),
roda os validadores e o sanitizador em simulação e entrega um checklist em Markdown. Nunca grava arquivos, nunca roda
sincronizar com -Aplicar, nunca faz commit, push nem escreve no Jira ou no PR: essas ações continuam humanas (AGENTS.md,
"Cadência semanal de documentação").

Modos:
- -Detectar: só verifica se há trabalho em andamento e emite JSON. Código de saída 0 = livre, 3 = em andamento ou
  indeterminado (peça confirmação humana antes de executar o fechamento), 2 = erro (worktree não encontrado).
- padrão: gera o checklist. Código de saída 0 = sem pendência bloqueante, 1 = há pendências, 2 = erro.

Sinal de trabalho em andamento: arquivos não commitados no worktree. Quem usa o Orca pode incluir também as sessões de
agente (estado working, blocked ou waiting) com -ComOrca; se ele não responder, o resultado é indeterminado (trate como em
andamento). -SemOrca é aceito só por compatibilidade: não consultar o Orca já é o padrão.

.EXAMPLE
.\scripts\fechamento-semanal.ps1 -Detectar
.\scripts\fechamento-semanal.ps1
.\scripts\fechamento-semanal.ps1 -Semana 2026-w48
.\scripts\fechamento-semanal.ps1 -Worktree C:\caminho\do\worktree
.\scripts\fechamento-semanal.ps1 -ComOrca
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidatePattern('^\d{4}-w\d{2}$')][string]$Semana,
    [string]$Worktree,
    [string]$Base = 'main',
    [switch]$Detectar,
    [switch]$ComOrca,
    [switch]$SemOrca,
    [string[]]$IgnorarSessao = @()
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')
$utf8 = [System.Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = $utf8
$OutputEncoding = $utf8
$usarOrca = $ComOrca -and -not $SemOrca

# --- Localização do worktree da semana ----------------------------------------------------------
if (-not $Semana) {
    $hoje = (Get-Date).ToUniversalTime().AddHours(-3)   # Brasília, como no relatório mensal
    $Semana = '{0}-w{1:00}' -f [System.Globalization.ISOWeek]::GetYear($hoje), [System.Globalization.ISOWeek]::GetWeekOfYear($hoje)
}
$branchEsperada = "docs/atualizacao-semanal-$Semana"

function Find-WorktreeDaBranch([string]$Repo, [string]$Branch) {
    $linhas = @(& git -C $Repo worktree list --porcelain 2>$null)
    if ($LASTEXITCODE -ne 0) { return $null }
    $atual = $null
    foreach ($l in $linhas) {
        if ($l -like 'worktree *') { $atual = $l.Substring(9) }
        elseif ($l -eq "branch refs/heads/$Branch") { return $atual }
    }
    return $null
}

function Exit-Erro([string]$Mensagem) {
    if ($Detectar) { [ordered]@{ semana = $Semana; branch = $branchEsperada; erro = $Mensagem } | ConvertTo-Json -Compress | Write-Output }
    else { Write-Output "ERRO: $Mensagem" }
    exit 2
}

if ($Worktree) {
    if (-not (Test-Path -LiteralPath $Worktree -PathType Container)) { Exit-Erro "worktree não encontrado: $Worktree" }
    $Worktree = (Resolve-Path -LiteralPath $Worktree).Path
}
else {
    $Worktree = Find-WorktreeDaBranch $script:RepoRoot $branchEsperada
    if (-not $Worktree) { Exit-Erro "nenhum worktree com a branch $branchEsperada (crie a branch semanal ou informe -Worktree)" }
}
$branchAtual = (& git -C $Worktree branch --show-current 2>$null | Out-String).Trim()
$aci = Join-Path $Worktree 'acionamentos'
$scriptsWt = Join-Path $Worktree 'scripts'

# --- Detecção de trabalho em andamento ----------------------------------------------------------
function Get-SessoesAtivas {
    if (-not $usarOrca) { return @{ Consultado = $false; Erro = $null; Sessoes = @() } }
    if (-not (Get-Command orca -ErrorAction SilentlyContinue)) { return @{ Consultado = $false; Erro = 'CLI orca não encontrado'; Sessoes = @() } }
    try {
        $json = (& orca agent list --worktree "path:$($Worktree.Replace('\', '/'))" --json 2>$null | Out-String) | ConvertFrom-Json
    }
    catch { return @{ Consultado = $false; Erro = 'resposta do orca ilegível'; Sessoes = @() } }
    if (-not $json.ok) { return @{ Consultado = $false; Erro = "orca: $($json.error.code)"; Sessoes = @() } }
    # Só metadados: o texto das conversas (lastAssistantMessage) não é exposto.
    $ativas = @($json.result.agents | Where-Object { $_.state -in 'working', 'blocked', 'waiting' -and $_.orcaSessionId -notin $IgnorarSessao } |
            ForEach-Object { [ordered]@{ sessao = $_.orcaSessionId; agente = $_.agent; titulo = $_.title; estado = $_.state } })
    return @{ Consultado = $true; Erro = $null; Sessoes = $ativas }
}

$git = @('-C', $Worktree, '-c', 'core.quotepath=off')
$naoCommitados = @(& git @git status --porcelain --untracked-files=all 2>$null | Where-Object { $_ })
$orca = Get-SessoesAtivas
$indeterminado = $usarOrca -and -not $orca.Consultado
$emAndamento = ($orca.Sessoes.Count -gt 0) -or ($naoCommitados.Count -gt 0)

if ($Detectar) {
    $motivos = @()
    if ($orca.Sessoes.Count) { $motivos += "$($orca.Sessoes.Count) sessão(ões) de agente ativa(s)" }
    if ($naoCommitados.Count) { $motivos += "$($naoCommitados.Count) arquivo(s) não commitado(s)" }
    if ($indeterminado) { $motivos += "sessões do Orca não verificadas ($($orca.Erro))" }
    [ordered]@{
        semana         = $Semana
        branch         = $branchAtual
        worktree       = $Worktree
        emAndamento    = $emAndamento
        indeterminado  = $indeterminado
        sessoesAtivas  = @($orca.Sessoes)
        naoCommitados  = $naoCommitados.Count
        motivos        = $motivos
    } | ConvertTo-Json -Depth 4 | Write-Output
    if ($emAndamento -or $indeterminado) { exit 3 }
    exit 0
}

# --- Checklist ----------------------------------------------------------------------------------
$pendencias = [System.Collections.Generic.List[string]]::new()
$saida = [System.Collections.Generic.List[string]]::new()
function Add-Linha([string]$Texto = '') { [void]$saida.Add($Texto) }

function Invoke-ScriptDoWorktree([string]$Nome, [string[]]$Argumentos) {
    $texto = & pwsh -NoProfile -File (Join-Path $scriptsWt $Nome) @Argumentos 2>&1 | Out-String
    return @{ Codigo = $LASTEXITCODE; Saida = $texto }
}

Add-Linha "# Fechamento semanal $Semana"
Add-Linha
Add-Linha "- Branch: ``$branchAtual``"
Add-Linha "- Worktree: ``$Worktree``"
Add-Linha "- Base de comparação: ``$Base``"
if ($branchAtual -ne $branchEsperada) {
    $pendencias.Add("branch do worktree ($branchAtual) difere da esperada ($branchEsperada)")
}

# 1) Trabalho em andamento (informativo; a decisão de seguir é humana)
Add-Linha
Add-Linha '## 1. Trabalho em andamento'
if ($indeterminado) { Add-Linha "- Sessões do Orca: não verificadas ($($orca.Erro))." }
elseif ($orca.Sessoes.Count) { foreach ($s in $orca.Sessoes) { Add-Linha "- Sessão ativa: $($s.agente) / $($s.estado) / $($s.titulo)" } }
elseif ($usarOrca) { Add-Linha '- Nenhuma sessão de agente ativa no worktree.' }
Add-Linha ("- Arquivos não commitados: {0}" -f $naoCommitados.Count)
$naoCommitados | Select-Object -First 20 | ForEach-Object { Add-Linha "  - ``$_``" }
if ($emAndamento -or $indeterminado) { $pendencias.Add('há trabalho em andamento ou não verificado: o checklist pode estar incompleto') }

# 2) Casos alterados na semana (commits desde a base + alterações locais)
$alterados = [System.Collections.Generic.SortedSet[string]]::new()
$null = & git @git rev-parse --verify --quiet $Base 2>$null
$baseOk = $LASTEXITCODE -eq 0
$caminhos = @()
if ($baseOk) { $caminhos += @(& git @git diff --name-only "$Base...HEAD" -- acionamentos 2>$null) }
$caminhos += @($naoCommitados | ForEach-Object { ($_.Substring(3) -split ' -> ')[-1].Trim('"') })
foreach ($c in $caminhos) {
    if ($c -match '^acionamentos/([^/]+)/') { [void]$alterados.Add($Matches[1]) }
}
$casosAlterados = @($alterados | Where-Object { Test-Path -LiteralPath (Join-Path $aci $_) -PathType Container })
Add-Linha
Add-Linha '## 2. Casos alterados na semana'
if (-not $baseOk) { Add-Linha "- AVISO: a base ``$Base`` não existe no worktree; só as alterações locais foram consideradas." }
if ($casosAlterados.Count) {
    foreach ($caso in $casosAlterados) {
        $fm = Get-Frontmatter (Join-Path $aci "$caso/01-problema.md")
        Add-Linha ("- ``{0}`` (jira: {1}, situacao: {2})" -f $caso, $fm.Campos['jira'], $fm.Campos['situacao'])
    }
}
else { Add-Linha '- Nenhum caso alterado.' }

# 3) Validadores
Add-Linha
Add-Linha '## 3. Validadores'
$v = Invoke-ScriptDoWorktree 'validate-acionamentos.ps1' @('-RootPath', $aci)
$erros = @($v.Saida -split "`r?`n" | Where-Object { $_ -match '^ERROR:' })
$resumo = @($v.Saida -split "`r?`n" | Where-Object { $_ -match '^(CASOS_ANALISADOS|ERRORS|WARNINGS):' }) -join ' | '
Add-Linha ("- validate-acionamentos: {0} ({1})" -f $(if ($v.Codigo -eq 0) { 'ok' } else { 'FALHOU' }), $resumo)
$erros | Select-Object -First 30 | ForEach-Object { Add-Linha "  - $_" }
if ($v.Codigo -ne 0) { $pendencias.Add('validate-acionamentos reprovou') }

$h = Invoke-ScriptDoWorktree 'validate-repository-hygiene.ps1' @('-RootPath', $Worktree, '-ValidateLinks')
$errosH = @($h.Saida -split "`r?`n" | Where-Object { $_ -match '^ERROR' })
$resumoH = @($h.Saida -split "`r?`n" | Where-Object { $_ -match '^RESUMO:' }) -join ''
Add-Linha ("- validate-repository-hygiene: {0} ({1})" -f $(if ($h.Codigo -eq 0) { 'ok' } else { 'FALHOU' }), $resumoH)
$errosH | Select-Object -First 30 | ForEach-Object { Add-Linha "  - $_" }
if ($h.Codigo -ne 0) { $pendencias.Add('validate-repository-hygiene reprovou') }

# 4) Sanitização (simulação) dos casos alterados
Add-Linha
Add-Linha '## 4. Sanitização (simulação, nada gravado)'
foreach ($caso in $casosAlterados) {
    $s = Invoke-ScriptDoWorktree 'sanitizar-evidencias.ps1' @('-Path', (Join-Path $aci $caso))
    $n = if ($s.Saida -match 'com altera\S*:\s*(\d+)') { [int]$Matches[1] } else { -1 }
    if ($s.Codigo -ne 0 -or $n -lt 0) { Add-Linha "- ``$caso``: falha ao simular"; $pendencias.Add("sanitização de $caso não pôde ser simulada") }
    elseif ($n -gt 0) {
        $tipos = @($s.Saida -split "`r?`n" | Where-Object { $_ -match '^\s+([a-z0-9-]+)\s+(\d+)\s*$' } | ForEach-Object { "$($Matches[1]): $($Matches[2])" }) -join ', '
        Add-Linha "- ``$caso``: $n arquivo(s) com valor a mascarar $(if ($tipos) { "($tipos)" })"
        $pendencias.Add("sanitizar $caso (revise e rode sanitizar-evidencias.ps1 -Aplicar)")
    }
    else { Add-Linha "- ``$caso``: nada a mascarar" }
}
if (-not $casosAlterados.Count) { Add-Linha '- Nenhum caso alterado.' }

# 5) Numeração dos arquivos (01 a 11 canônicos; extras a partir de 12, sem repetir prefixo)
Add-Linha
Add-Linha '## 5. Numeração dos arquivos'
$achouNumeracao = $false
foreach ($caso in $casosAlterados) {
    $prefixos = @{}
    foreach ($arq in Get-ChildItem -LiteralPath (Join-Path $aci $caso) -File) {
        if ($arq.Name -notmatch '^(\d+)-') { continue }
        $num = [int]$Matches[1]
        if ($num -le 11 -and $arq.Name -notin $script:NomesCanonicos) {
            Add-Linha "- ``$caso/$($arq.Name)``: prefixo 01 a 11 reservado aos arquivos canônicos"; $achouNumeracao = $true
        }
        elseif ($num -ge 12) {
            if ($prefixos.ContainsKey($num)) { Add-Linha "- ``$caso/$($arq.Name)``: prefixo $num repetido"; $achouNumeracao = $true }
            $prefixos[$num] = $true
        }
    }
}
if ($achouNumeracao) { $pendencias.Add('arquivos fora da numeração 01 a 11') } else { Add-Linha '- Nenhum arquivo fora da regra.' }

# 6) ia: do 01 com linha no Registro de IA do 08
Add-Linha
Add-Linha '## 6. IA registrada (01 x Registro de IA do 08)'
$achouIa = $false
foreach ($caso in $casosAlterados) {
    $fm = Get-Frontmatter (Join-Path $aci "$caso/01-problema.md")
    if ($fm.Campos['modelo'] -ne '2') { continue }
    $p08 = Join-Path $aci "$caso/08-retomada.md"
    $ferramentas = @()
    if (Test-Path -LiteralPath $p08) {
        $m = [regex]::Match((Read-TextoUtf8 $p08), '(?ms)^## Registro de IA\s*$(.*?)(?=^## |\z)')
        if ($m.Success) {
            $ferramentas = @($m.Groups[1].Value -split "`n" | Where-Object { $_ -match '^\|' -and $_ -notmatch '^\|\s*-' } |
                    ForEach-Object { ($_.Trim('|') -split '\|')[1] } | Where-Object { $_ } | ForEach-Object { $_.Trim().ToLowerInvariant() })
        }
    }
    foreach ($ia in @($fm.Campos['ia'])) {
        if (-not $ia) { continue }
        if (-not ($ferramentas | Where-Object { $_ -match [regex]::Escape($ia.ToLowerInvariant()) })) {
            Add-Linha "- ``$caso``: ia ``$ia`` sem linha no Registro de IA do 08"; $achouIa = $true
        }
    }
}
if ($achouIa) { $pendencias.Add('ia: sem registro correspondente no 08') } else { Add-Linha '- Todas as IAs do 01 têm registro no 08.' }

# 7) Relatório 09 em branco (o que foi recebido, analisado e feito)
Add-Linha
Add-Linha '## 7. Relatório 09 (recebido, analisado e feito)'
$achou09 = $false
foreach ($caso in $casosAlterados) {
    $fm = Get-Frontmatter (Join-Path $aci "$caso/01-problema.md")
    if ($fm.Campos['modelo'] -ne '2') { continue }
    $p09 = Join-Path $aci "$caso/09-relatorio-inicio-fim.html"
    if (-not (Test-Path -LiteralPath $p09)) { continue }
    $s09 = Get-Situacao09 (Read-TextoUtf8 $p09)
    if ($s09.EmBranco) {
        $detalhe = if ($s09.Bootstrap) { 'ainda com o texto de abertura' } else { "$($s09.Pendentes) campos 'não identificado'" }
        Add-Linha "- ``$caso``: 09 em branco ($detalhe)"; $achou09 = $true
    }
}
if ($achou09) { $pendencias.Add('09 em branco: registre o que foi recebido, analisado e feito (Infra/DevOps ou DEV)') } else { Add-Linha '- Todos os casos alterados têm o 09 preenchido.' }

# 8) INDEX.md (simulação do sincronizar)
Add-Linha
Add-Linha '## 8. INDEX.md'
# Usa o sincronizar do próprio worktree, sem -Aplicar (simulação: não grava o INDEX.md).
$sinc = Invoke-ScriptDoWorktree 'sincronizar-acionamentos.ps1' @('-RootPath', $aci)
if ($sinc.Saida -match 'INDEX\.md já está atualizado') { Add-Linha '- INDEX.md já está atualizado.' }
elseif ($sinc.Saida -match 'INDEX\.md mudaria') { Add-Linha '- INDEX.md mudaria: rode `scripts/sincronizar-acionamentos.ps1 -Aplicar` no worktree.'; $pendencias.Add('regenerar o INDEX.md') }
else { Add-Linha '- Não foi possível simular o sincronizar.'; $pendencias.Add('simulação do sincronizar falhou') }

# Resumo e ações humanas
Add-Linha
Add-Linha '## Pendências'
if ($pendencias.Count) { $pendencias | ForEach-Object { Add-Linha "- [ ] $_" } } else { Add-Linha '- Nenhuma.' }
Add-Linha
Add-Linha '## Ações que continuam com você'
Add-Linha '- [ ] Revisar e sanitizar as evidências'
Add-Linha '- [ ] `scripts/sincronizar-acionamentos.ps1 -Aplicar`, se o INDEX.md mudou'
Add-Linha '- [ ] Commit por caso, com caminhos explícitos, e push para o PR semanal'
Add-Linha '- [ ] Marcar o PR como pronto para revisão'

$saida | Write-Output
if ($pendencias.Count) { exit 1 }
exit 0
