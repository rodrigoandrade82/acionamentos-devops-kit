<#
.SYNOPSIS
Valida allowlist de extensões, artefatos proibidos, tamanho, segredos e links relativos, sem imprimir valores sensíveis.

.DESCRIPTION
É o detector único do repositório: roda no hook pre-push e no CI. Respeita o .gitignore quando o
diretório é um repositório Git; fora do Git ignora anexos/trabalho e relatorios/.

.EXAMPLE
.\scripts\validate-repository-hygiene.ps1 -RootPath . -ValidateLinks
.\scripts\validate-repository-hygiene.ps1 -RootPath . -ChangedOnly -BaseRef origin/main
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$RootPath = (Split-Path -Parent $PSScriptRoot),
    [switch]$ChangedOnly,
    [string]$BaseRef,
    [switch]$ValidateLinks,
    [long]$MaxReviewBytes = 1MB,
    [long]$MaxAllowedBytes = 10MB
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

$raiz = (Resolve-Path -LiteralPath $RootPath).Path.TrimEnd('\', '/')
$erros = [System.Collections.Generic.List[string]]::new()
$avisos = [System.Collections.Generic.List[string]]::new()
function Add-Erro([string]$Path, [string]$Motivo) { [void]$erros.Add("ERROR: $Path — $Motivo") }
function Add-Aviso([string]$Path, [string]$Motivo) { [void]$avisos.Add("WARNING: $Path — $Motivo") }

$extensoesGerais = @('.md', '.html', '.ps1', '.py', '.json', '.css', '.js', '.yml', '.yaml', '.txt', '.png', '.jpg', '.jpeg', '.pdf', '.gitignore', '.gitattributes', '.gitkeep', '.toml', '.gitleaksignore')
$extensoesDeTexto = @('.md', '.html', '.txt', '.json', '.yml', '.yaml', '.ps1', '.py', '.css', '.js', '.toml', '.gitleaksignore')
$semExtensaoPermitidos = '^(\.githooks/[^/]+|LICENSE|\.gitignore|\.gitattributes|\.github/CODEOWNERS)$'
$proibidos = @(
    @{ Padrao = '(^|/)\.terraform(/|$)'; Motivo = '.terraform/' },
    @{ Padrao = '(^|/)terraform\.tfstate(\..*)?$'; Motivo = 'Terraform state' },
    @{ Padrao = '(^|/)node_modules(/|$)'; Motivo = 'dependências Node' },
    @{ Padrao = '(^|/)(bin|obj|dist|build|coverage|\.cache)(/|$)'; Motivo = 'build/cache' },
    @{ Padrao = '(^|/).*credential-report.*\.(csv|json)$'; Motivo = 'export sensível' },
    @{ Padrao = '(^|/).*github-secret-scanning.*\.json$'; Motivo = 'export sensível' },
    @{ Padrao = '(^|/)\.env$|(^|/)\.env\.(?!example$).+'; Motivo = 'arquivo de ambiente' },
    @{ Padrao = '(^|/)(kubeconfig[^/]*|.*\.(pem|key|p12|pfx|crt))$'; Motivo = 'credencial/material criptográfico' }
)

# --- Enumeração dos arquivos -------------------------------------------------------------------
$emGit = $false
if (Get-Command git -ErrorAction SilentlyContinue) {
    $null = & git -C $raiz rev-parse --is-inside-work-tree 2>$null
    if ($LASTEXITCODE -eq 0) { $emGit = $true }
}

$relativos = [System.Collections.Generic.List[string]]::new()
if ($emGit) {
    foreach ($p in @(& git -C $raiz ls-files --cached --others --exclude-standard)) {
        if (Test-Path -LiteralPath (Join-Path $raiz $p) -PathType Leaf) { $relativos.Add($p.Replace('\', '/')) }
    }
}
else {
    foreach ($f in Get-ChildItem -LiteralPath $raiz -File -Recurse -Force -ErrorAction SilentlyContinue) {
        $rel = $f.FullName.Substring($raiz.Length).TrimStart('\', '/').Replace('\', '/')
        if ($rel -match '(^|/)\.git(/|$)') { continue }
        if ($rel -match '^acionamentos/[^/]+/anexos/trabalho(/|$)') { continue }
        if ($rel -match '^relatorios/' -and $rel -notmatch '^relatorios/(\.gitkeep|README\.md)$') { continue }
        if ($rel -match '(^|/)__pycache__(/|$)' -or $rel -match '\.pyc$') { continue }
        $relativos.Add($rel)
    }
}

$alterados = $null
if ($ChangedOnly) {
    if ([string]::IsNullOrWhiteSpace($BaseRef)) { $BaseRef = 'HEAD^' }
    $lista = @(& git -C $raiz diff --name-only "$BaseRef...HEAD" 2>$null)
    if ($LASTEXITCODE -ne 0) { throw "Não foi possível obter os arquivos alterados a partir de '$BaseRef'." }
    $alterados = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($p in $lista) { [void]$alterados.Add($p.Replace('\', '/')) }
}

foreach ($rel in $relativos) {
    if ($ChangedOnly -and -not $alterados.Contains($rel)) { continue }
    $arquivo = Get-Item -LiteralPath (Join-Path $raiz $rel) -Force
    $ext = $arquivo.Extension.ToLowerInvariant()

    foreach ($regra in $proibidos) { if ($rel -match $regra.Padrao) { Add-Erro $rel $regra.Motivo; break } }

    if ($rel -match '^acionamentos/([^/]+)/(.+)$') {
        $dentro = $Matches[2]
        $classe = Get-ClasseDeArquivo $dentro
        if ($classe.Classe -ne 'manter') { Add-Erro $rel $classe.Motivo }
    }
    elseif ($rel -eq 'acionamentos/INDEX.md' -or $rel -eq 'acionamentos/.gitkeep') { }
    elseif ($ext -eq '') {
        if ($rel -notmatch $semExtensaoPermitidos) { Add-Erro $rel 'arquivo sem extensão fora da allowlist' }
    }
    elseif ($extensoesGerais -notcontains $ext) { Add-Erro $rel "extensão fora da allowlist ($ext)" }

    if ($ext -eq '.ps1') {
        # O Windows PowerShell 5.1 lê UTF-8 sem BOM como ANSI e corrompe acentos no texto que o script gera.
        $bytesPs1 = [System.IO.File]::ReadAllBytes($arquivo.FullName)
        $temBom = ($bytesPs1.Length -ge 3 -and $bytesPs1[0] -eq 239 -and $bytesPs1[1] -eq 187 -and $bytesPs1[2] -eq 191)
        if (-not $temBom -and ($bytesPs1 | Where-Object { $_ -gt 127 } | Select-Object -First 1)) { Add-Erro $rel 'script .ps1 com caracteres não ASCII e sem BOM UTF-8; salve como UTF-8 com BOM (o Windows PowerShell 5.1 corrompe os acentos sem ele)' }
    }

    if ($arquivo.Length -gt $MaxAllowedBytes) { Add-Erro $rel ('arquivo excede ' + [math]::Round($MaxAllowedBytes / 1MB) + ' MiB') }
    elseif ($arquivo.Length -gt $MaxReviewBytes -and $rel -match '^acionamentos/') { Add-Aviso $rel ('arquivo excede ' + [math]::Round($MaxReviewBytes / 1MB) + ' MiB; justificar em 03-evidencias.md') }

    if ($arquivo.Length -le 5MB -and $extensoesDeTexto -contains $ext) {
        $texto = Read-TextoUtf8 $arquivo.FullName
        if ($texto -match '[\x00-\x08\x0B\x0C\x0E-\x1F]') { Add-Erro $rel 'caractere de controle (NUL, form feed etc.) em arquivo de texto; provável escape quebrado' }
        if ($rel -match '^\.github/workflows/[^/]+\.ya?ml$') {
            # Actions de terceiros precisam estar fixadas por SHA de commit (a tag é mutável); ações locais (./) e docker:// ficam de fora
            foreach ($u in [regex]::Matches($texto, '(?m)^\s*(?:-\s*)?uses:\s*([^\s#]+)')) {
                $alvo = $u.Groups[1].Value
                if ($alvo -notmatch '^(\./|docker://)' -and $alvo -notmatch '@[0-9a-f]{40}$') { Add-Erro $rel "action sem SHA fixado: $alvo (use @<sha de 40 caracteres> e registre a versão em comentário)" }
            }
        }
        if ($rel -like 'base-conhecimento/*' -and $ext -eq '.md') {
            # Base de conhecimento: sem ID de conta (12 dígitos) e com frontmatter obrigatório (docs/promocao-base-conhecimento.md)
            if ($texto -match '(?<!\d)\d{12}(?!\d)') { Add-Erro $rel 'ID de conta (12 dígitos) na base-conhecimento; mascare como <account-id-N>' }
            $fmBase = Get-Frontmatter $arquivo.FullName
            if (-not $fmBase.Existe) { Add-Erro $rel 'base-conhecimento sem frontmatter' }
            else {
                $cb = $fmBase.Campos
                foreach ($k in 'knowledge_type', 'status', 'owner', 'source', 'historical') {
                    if (-not $cb.Contains($k) -or [string]::IsNullOrWhiteSpace([string]$cb[$k])) { Add-Erro $rel "base-conhecimento: frontmatter sem '$k'" }
                }
                $validos = @{
                    knowledge_type = @('case_history', 'reference', 'troubleshooting', 'runbook', 'index', 'template', 'dashboard', 'project', 'script')
                    status         = @('current', 'historical', 'approved', 'needs_review')
                    risk_level     = @('low', 'medium', 'high', 'critical')
                    review_status  = @('pending', 'reviewed')
                }
                foreach ($k in $validos.Keys) {
                    if ($cb.Contains($k) -and -not [string]::IsNullOrWhiteSpace([string]$cb[$k]) -and $validos[$k] -notcontains [string]$cb[$k]) {
                        Add-Erro $rel "base-conhecimento: valor inválido em ${k}: '$($cb[$k])' (use: $($validos[$k] -join ', '))"
                    }
                }
                if (([string]$cb['owner']) -match 'NEEDS_HUMAN_VALIDATION' -or ([string]$cb['status']) -eq 'needs_review') { Add-Aviso $rel 'base-conhecimento: validação humana pendente' }
            }
        }
        $achados = @(Find-Segredos $texto)
        if ($achados.Count) {
            $tipos = (@($achados | ForEach-Object { $_.Nome } | Select-Object -Unique)) -join ', '
            Add-Erro $rel "padrão de segredo detectado (tipos: $tipos); valor não exibido"
        }
    }
}

$gitAninhado = @(Get-ChildItem -LiteralPath $raiz -Directory -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq '.git' -and $_.FullName -ne (Join-Path $raiz '.git') })
foreach ($d in $gitAninhado) { Add-Erro ($d.FullName.Substring($raiz.Length).TrimStart('\', '/').Replace('\', '/')) 'diretório .git aninhado/worktree' }

if ($ValidateLinks) {
    foreach ($rel in $relativos) {
        if (([System.IO.Path]::GetExtension($rel)).ToLowerInvariant() -ne '.md') { continue }
        if ($ChangedOnly -and -not $alterados.Contains($rel)) { continue }
        $arquivo = Join-Path $raiz $rel
        $md = Read-TextoUtf8 $arquivo
        $semCodigo = [regex]::Replace($md, '(?ms)^[ \t]{0,3}```[^\n]*\n.*?^[ \t]{0,3}```[ \t]*$', '')
        $semCodigo = [regex]::Replace($semCodigo, '(?ms)^[ \t]{0,3}~~~[^\n]*\n.*?^[ \t]{0,3}~~~[ \t]*$', '')
        $semCodigo = [regex]::Replace($semCodigo, '`[^`\n]*`', '')
        foreach ($m in [regex]::Matches($semCodigo, '\[[^\]]+\]\(([^)]+)\)')) {
            $alvo = $m.Groups[1].Value.Trim()
            if ($alvo -match '^(https?|mailto):' -or [string]::IsNullOrWhiteSpace($alvo)) { continue }
            $alvo = $alvo.Split('#')[0]
            if ([string]::IsNullOrWhiteSpace($alvo)) { continue }
            $alvo = [uri]::UnescapeDataString($alvo)
            if (-not (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $arquivo) $alvo))) { Add-Erro $rel "link relativo quebrado ($alvo)" }
        }
    }
}

if ($erros.Count -eq 0 -and $avisos.Count -eq 0) { Write-Output 'PASS: nenhuma violação encontrada' }
$avisos | ForEach-Object { Write-Output $_ }
$erros | ForEach-Object { Write-Output $_ }
$ok = if ($erros.Count -eq 0) { 1 } else { 0 }
Write-Output ('RESUMO: PASS={0} WARNING={1} ERROR={2}' -f $ok, $avisos.Count, $erros.Count)
if ($erros.Count -gt 0) { exit 1 }
exit 0
