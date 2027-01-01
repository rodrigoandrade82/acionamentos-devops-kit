#Requires -Version 7.0
# Funções compartilhadas pelos scripts de scripts/. Uso:
#   . (Join-Path $PSScriptRoot 'lib/comum.ps1')
# Não executa nada por si só.

$script:RepoRoot = (Resolve-Path -LiteralPath (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))).Path

# --- Regras da allowlist -------------------------------------------------------------
$script:ExtRaiz = @('.md', '.html')
$script:ExtEvidencias = @('.md', '.png', '.jpg', '.jpeg', '.pdf')
$script:ExtAprovacao = @('.png', '.jpg', '.jpeg', '.pdf')
$script:ExtRelatorios = @('.html')
$script:PastasRaizPermitidas = @('anexos', 'relatorios')
$script:PastasAnexoPermitidas = @('evidencias', 'aprovacao', 'trabalho')
$script:PastaRejeitada = '(?i)(node_modules|worktree|clone|checkout|snapshot-de-repo|^\.git$)'
$script:NomeCanonicoDeCaso = '^(0[1-9]|10|11)-[a-z0-9._-]+\.(md|html)$'
$script:ProfundidadeMaximaEvidencias = 3
# Arquivos canônicos do acionamento (01 a 11). Qualquer outro arquivo numerado usa 12 ou mais.
$script:NomesCanonicos = @(
    '01-problema.md', '02-contexto.md', '03-evidencias.md', '04-analise.md', '04-analise-ia.md', '05-correcao-sugerida.md',
    '06-validacao.md', '07-retrospectiva.md', '08-retomada.md', '09-relatorio-inicio-fim.html', '10-relatorio-custos.html',
    '11-relatorio-gerencial.html')
$script:PadraoNomeDeCaso = '^\d{4}-\d{2}-\d{2}_[a-z0-9][a-z0-9-]*_[a-z0-9][a-z0-9.-]*$'
$script:PadraoChaveJira = '^[A-Za-z][A-Za-z0-9]+-\d+$'

function Convert-ToSlug([string]$Text) {
    $slug = $Text.ToLowerInvariant()
    $slug = $slug -replace '[áàãâä]', 'a' -replace '[éèêë]', 'e' -replace '[íìîï]', 'i'
    $slug = $slug -replace '[óòõôö]', 'o' -replace '[úùûü]', 'u' -replace 'ç', 'c'
    return ($slug -replace '[^a-z0-9]+', '-').Trim('-')
}

function Test-ChaveJira([string]$Chave) {
    return $Chave -match $script:PadraoChaveJira
}

# Valor que sobrou de um exemplo ou template: <solicitante>, <nome do solicitante>, [[PREENCHER]], {{TOKEN}}.
function Test-ValorPlaceholder([string]$Valor) {
    if ([string]::IsNullOrWhiteSpace($Valor)) { return $false }
    return $Valor -match '^\s*<.*>\s*$|<[\w\-./]+>|\[\[[A-Z_]+\]\]|\{\{[A-Z0-9_]+\}\}'
}

# Recusa o valor se parecer placeholder. $Valores aceita string ou lista (ex.: -Ia).
function Assert-SemPlaceholder([string]$Parametro, [object]$Valores) {
    foreach ($v in @($Valores)) {
        if (Test-ValorPlaceholder ([string]$v)) { throw "O valor de -$Parametro parece um placeholder ('$v'): informe o valor real, sem os sinais < >." }
    }
}

function Replace-Tokens([string]$Content, [hashtable]$Tokens) {
    foreach ($key in $Tokens.Keys) { $Content = $Content.Replace("{{$key}}", [string]$Tokens[$key]) }
    return [regex]::Replace($Content, '\{\{[A-Z0-9_]+\}\}', 'não identificado')
}

function Read-TextoUtf8([string]$Path) {
    return [System.IO.File]::ReadAllText($Path, [System.Text.UTF8Encoding]::new($false)).Replace("`r`n", "`n")
}

function Write-TextoUtf8([string]$Path, [string]$Text) {
    [System.IO.File]::WriteAllText($Path, $Text, [System.Text.UTF8Encoding]::new($false))
}

# --- Frontmatter --------------------------------------------------------------------------------
function Get-Frontmatter([string]$Path) {
    $resultado = [ordered]@{ Existe = $false; Campos = [ordered]@{}; Corpo = '' }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $resultado }
    $texto = Read-TextoUtf8 $Path
    $m = [regex]::Match($texto, '^---\n(.*?)\n---\n', [System.Text.RegularExpressions.RegexOptions]::Singleline)
    if (-not $m.Success) { $resultado.Corpo = $texto; return $resultado }
    $resultado.Existe = $true
    $resultado.Corpo = $texto.Substring($m.Length)
    foreach ($linha in $m.Groups[1].Value.Split("`n")) {
        $campo = [regex]::Match($linha, '^([A-Za-z_][A-Za-z0-9_-]*):[ \t]*(.*)$')
        if (-not $campo.Success) { continue }
        $valor = $campo.Groups[2].Value.Trim()
        if ($valor -notmatch '^["'']') { $valor = ($valor -replace '\s+#.*$', '').Trim() }
        if ($valor -match '^\[(.*)\]$') {
            $itens = @($Matches[1].Split(',') | ForEach-Object { $_.Trim().Trim('"', "'") } | Where-Object { $_ -ne '' })
            $resultado.Campos[$campo.Groups[1].Value] = $itens
        }
        else {
            $resultado.Campos[$campo.Groups[1].Value] = $valor.Trim('"', "'")
        }
    }
    return $resultado
}

# Lê a decisão de promoção à base-conhecimento de um caso.
# Decisao: 'sim' ou 'nao' (caixa marcada em "Deve virar entrada na base-conhecimento?" do 07) ou 'indefinida'
# (nenhuma ou as duas marcadas). Promovido: o 08 registra "Promovido à base: base-conhecimento/...".
function Get-DecisaoPromocao([string]$Dir) {
    $resultado = [pscustomobject]@{ Decisao = 'indefinida'; Promovido = $false }
    $p07 = Join-Path $Dir '07-retrospectiva.md'
    if (Test-Path -LiteralPath $p07 -PathType Leaf) {
        $t07 = Read-TextoUtf8 $p07
        $secao = [regex]::Match($t07, '(?ims)^##[^\n]*base-conhecimento[^\n]*\n(?<s>.*?)(?=^## |\z)')
        if ($secao.Success) {
            $s = $secao.Groups['s'].Value
            $sim = $s -match '(?mi)^\s*-\s*\[x\]\s*Sim\b'
            # ã = "ã": escape para não depender da codificação do script (Windows PowerShell 5.1 lê UTF-8 sem BOM como ANSI)
            $nao = $s -match '(?mi)^\s*-\s*\[x\]\s*N(?:a|\u00E3)o\b'
            if ($sim -and -not $nao) { $resultado.Decisao = 'sim' }
            elseif ($nao -and -not $sim) { $resultado.Decisao = 'nao' }
        }
    }
    $p08 = Join-Path $Dir '08-retomada.md'
    if (Test-Path -LiteralPath $p08 -PathType Leaf) {
        $resultado.Promovido = ((Read-TextoUtf8 $p08) -match '(?i)Promovido (?:\u00E0|a) base\s*:\s*`?base-conhecimento/')
    }
    return $resultado
}

function Set-CampoFrontmatter([string]$Path, [string]$Chave, [string]$ValorFormatado) {
    $texto = Read-TextoUtf8 $Path
    $m = [regex]::Match($texto, '^---\n(.*?)\n---\n', [System.Text.RegularExpressions.RegexOptions]::Singleline)
    if (-not $m.Success) { throw "Sem frontmatter em $Path" }
    $bloco = $m.Groups[1].Value
    $padrao = '(?m)^' + [regex]::Escape($Chave) + ':.*$'
    if ($bloco -match $padrao) { $novo = [regex]::Replace($bloco, $padrao, { param($x) "${Chave}: $ValorFormatado" }) }
    else { $novo = $bloco + "`n${Chave}: $ValorFormatado" }
    Write-TextoUtf8 $Path ("---`n" + $novo + "`n---`n" + $texto.Substring($m.Length))
}

function ConvertTo-ListaInline([object]$Itens) {
    $lista = @($Itens | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
    if ($lista.Count -eq 0) { return '[]' }
    return '[' + ($lista -join ', ') + ']'
}

# --- Quarentena ---------------------------------------------------------------------------------
function Get-CaminhoQuarentena {
    if (-not [string]::IsNullOrWhiteSpace($env:DEVOPS_QUARENTENA)) { return $env:DEVOPS_QUARENTENA }
    return (Join-Path (Split-Path -Parent $script:RepoRoot) 'quarentena-acionamentos')
}

function Test-CaminhoDentroDoRepo([string]$Path) {
    $completo = [System.IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
    $raiz = $script:RepoRoot.TrimEnd('\', '/')
    return $completo.Equals($raiz, [StringComparison]::OrdinalIgnoreCase) -or
        $completo.StartsWith($raiz + [System.IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)
}

# --- Classificação de arquivos de um acionamento -------------------------------------------------
# Retorna 'manter' ou 'fora-da-allowlist' e o motivo, para um caminho relativo ao acionamento.
function Get-ClasseDeArquivo([string]$Relativo) {
    $rel = $Relativo.Replace('\', '/')
    $ext = [System.IO.Path]::GetExtension($rel).ToLowerInvariant()
    $partes = $rel.Split('/')
    if ($partes.Count -eq 1) {
        if ($script:ExtRaiz -contains $ext) { return @{ Classe = 'manter'; Motivo = '' } }
        return @{ Classe = 'fora-da-allowlist'; Motivo = "extensão $ext não permitida na raiz" }
    }
    if ($partes[0] -eq 'relatorios') {
        # Relatórios HTML de apoio do caso: um nível, só .html. O Markdown fica em anexos/evidencias/.
        if ($partes.Count -gt 2) { return @{ Classe = 'fora-da-allowlist'; Motivo = 'subpasta em relatorios/ não permitida' } }
        if ($script:ExtRelatorios -contains $ext) { return @{ Classe = 'manter'; Motivo = '' } }
        return @{ Classe = 'fora-da-allowlist'; Motivo = "extensão $ext não permitida em relatorios/" }
    }
    if ($partes[0] -ne 'anexos') { return @{ Classe = 'fora-da-allowlist'; Motivo = 'pasta fora de anexos/ e relatorios/' } }
    if ($partes.Count -eq 2) {
        if ($partes[1] -eq '.gitkeep') { return @{ Classe = 'manter'; Motivo = '' } }
        return @{ Classe = 'fora-da-allowlist'; Motivo = 'arquivo solto em anexos/' }
    }
    $sub = $partes[1]
    if ($sub -eq 'trabalho') { return @{ Classe = 'fora-da-allowlist'; Motivo = 'anexos/trabalho é local' } }
    if ($script:PastasAnexoPermitidas -notcontains $sub) { return @{ Classe = 'fora-da-allowlist'; Motivo = "pasta anexos/$sub não permitida" } }
    foreach ($pasta in $partes[1..($partes.Count - 2)]) {
        if ($pasta -match $script:PastaRejeitada) { return @{ Classe = 'fora-da-allowlist'; Motivo = "pasta rejeitada ($pasta)" } }
    }
    if ($partes[-1] -eq '.gitkeep') { return @{ Classe = 'manter'; Motivo = '' } }
    $permitidas = if ($sub -eq 'evidencias') { $script:ExtEvidencias } else { $script:ExtAprovacao }
    if ($permitidas -notcontains $ext) { return @{ Classe = 'fora-da-allowlist'; Motivo = "extensão $ext não permitida em anexos/$sub" } }
    $profundidade = $partes.Count - 3
    if ($profundidade -gt $script:ProfundidadeMaximaEvidencias) { return @{ Classe = 'fora-da-allowlist'; Motivo = 'profundidade acima de 3 níveis' } }
    if ($sub -eq 'evidencias' -and $partes[-1].ToLowerInvariant() -match $script:NomeCanonicoDeCaso) { return @{ Classe = 'fora-da-allowlist'; Motivo = 'nome canônico de acionamento em evidencias' } }
    return @{ Classe = 'manter'; Motivo = '' }
}

# --- Detector de segredos ------------------------------------------------------------
# Cada padrão tem a captura (Grupo) do valor. Placeholders, nomes de recurso, enumerações e datas são ignorados.
$script:PadroesSegredo = @(
    @{ Nome = 'chave-aws-id'; Regex = '\b(AKIA|ASIA)[0-9A-Z]{16}\b'; Grupo = 0; Sempre = $true },
    @{ Nome = 'token-github'; Regex = '\bgh[pousr]_[A-Za-z0-9]{30,}\b|\bgithub_pat_[A-Za-z0-9_]{20,}\b'; Grupo = 0; Sempre = $true },
    @{ Nome = 'token-slack'; Regex = '\bxox[baprs]-[A-Za-z0-9-]{10,}\b'; Grupo = 0; Sempre = $true },
    @{ Nome = 'chave-privada'; Regex = '-----BEGIN [A-Z ]*PRIVATE KEY-----'; Grupo = 0; Sempre = $true },
    @{ Nome = 'jwt'; Regex = '\beyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{10,}'; Grupo = 0; Sempre = $true },
    @{ Nome = 'token-em-url'; Regex = '[?&]token=([A-Za-z0-9_-]{16,})'; Grupo = 1; Sempre = $true },
    @{ Nome = 'bearer'; Regex = '(?i)Authorization:\s*Bearer\s+([A-Za-z0-9._~+/=-]{20,})'; Grupo = 1; Sempre = $false },
    @{ Nome = 'basic-auth'; Regex = '(?i)Authorization:\s*Basic\s+([A-Za-z0-9+/=]{12,})'; Grupo = 1; Sempre = $false },
    @{ Nome = 'aws-secret-atribuida'; Regex = '(?i)aws_secret_access_key\s*[=:]\s*["'']?([A-Za-z0-9/+=]{30,})'; Grupo = 1; Sempre = $false },
    @{ Nome = 'secretkey-atribuida'; Regex = '(?i)\b(?:aws)?secret(?:access)?key\s*[=:]\s*["'']?([A-Za-z0-9/+]{40})(?![A-Za-z0-9/+=])'; Grupo = 1; Sempre = $true },
    @{ Nome = 'url-com-credencial'; Regex = '\b[a-z][a-z0-9+.-]*://[^\s/:@<>"'']{2,}:([^\s/@<>"'']{4,})@'; Grupo = 1; Sempre = $false },
    @{ Nome = 'connstring-password'; Regex = '(?i)\b(?:Password|Pwd)\s*=\s*([^;\s"'']{6,})'; Grupo = 1; Sempre = $false },
    @{ Nome = 'json-segredo'; Regex = '(?i)"(?:password|passwd|secret|apikey|api_key|client_secret|token)"\s*:\s*"([^"]{8,})"'; Grupo = 1; Sempre = $false },
    @{ Nome = 'client-key-data'; Regex = 'client-(?:key|certificate)-data:\s*([A-Za-z0-9+/=]{40,})'; Grupo = 1; Sempre = $false },
    @{ Nome = 'pgpassword'; Regex = 'PGPASSWORD\s*=\s*(\S{4,})'; Grupo = 1; Sempre = $false },
    @{ Nome = 'atribuicao-senha'; Regex = '(?i)\b(?:password|passwd|senha|secret|token|apikey|api_key)\b\s*[=:]\s*["'']?([A-Za-z0-9/+_\-!@#%^&]{10,})'; Grupo = 1; Sempre = $false },
    @{ Nome = 'env-senha'; Regex = '(?m)^\s*(?:export\s+)?[A-Z0-9_]*(?:PASSWORD|SECRET|TOKEN|API_KEY|APIKEY)[A-Z0-9_]*\s*=\s*([A-Za-z0-9/+=_\-!@#%^&.]{10,})'; Grupo = 1; Sempre = $false }
)

function Test-ValorEhFalsoPositivo([string]$Valor) {
    if ([string]::IsNullOrWhiteSpace($Valor)) { return $true }
    if ($Valor -match '^(<|\$|\{|\*{3}|x{3}|`|\[REDACTED|REDACTED|\.\.\.|null$|none$|true$|false$)') { return $true }
    if ($Valor -match '^[A-Za-z0-9_.-]+(/[A-Za-z0-9_.+-]+)+$') { return $true }   # nome/caminho de recurso
    if ($Valor -match '^[A-Z][A-Z0-9_]{2,}$') { return $true }                      # enumeração em MAIÚSCULAS
    if ($Valor -match '^\d{4}-\d{2}-\d{2}$') { return $true }                       # data
    if ($Valor -cmatch '^[a-z0-9]+(-[a-z0-9]+)+$') { return $true }                 # nome de recurso em kebab-case (ex.: secret do Kubernetes)
    return $false
}

# Retorna lista de @{ Nome; Linha } sem expor o valor.
function Find-Segredos([string]$Texto) {
    $achados = [System.Collections.Generic.List[object]]::new()
    foreach ($p in $script:PadroesSegredo) {
        foreach ($m in [regex]::Matches($Texto, $p.Regex)) {
            $valor = $m.Groups[$p.Grupo].Value
            if (-not $p.Sempre -and (Test-ValorEhFalsoPositivo $valor)) { continue }
            $linha = ($Texto.Substring(0, $m.Index).Split("`n")).Count
            $achados.Add(@{ Nome = $p.Nome; Linha = $linha })
        }
    }
    return $achados
}

# --- Índice de acionamentos ---------------------------------------------------------------------
function Get-CasosDeAcionamento([string]$Root) {
    if (-not (Test-Path -LiteralPath $Root -PathType Container)) { return @() }
    return @(Get-ChildItem -LiteralPath $Root -Directory -Force | Where-Object { $_.Name -notmatch '^\.' } | Sort-Object Name)
}

function New-TextoDoIndice([string]$Root) {
    $linhas = [System.Collections.Generic.List[string]]::new()
    $contagem = @{ aberto = 0; encerrado = 0; descartado = 0; outro = 0 }
    $itens = foreach ($dir in (Get-CasosDeAcionamento $Root | Sort-Object Name -Descending)) {
        $fm = Get-Frontmatter (Join-Path $dir.FullName '01-problema.md')
        $c = $fm.Campos
        $situacao = if ($fm.Existe -and $c.Contains('situacao') -and $contagem.ContainsKey([string]$c['situacao'])) { [string]$c['situacao'] } else { 'outro' }
        $contagem[$situacao]++
        $get = { param($k) if ($fm.Existe -and $c.Contains($k)) { $v = $c[$k]; if ($v -is [array]) { ($v -join ', ') } else { [string]$v } } else { '-' } }
        $linha = '| [{0}]({0}/01-problema.md) | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} |' -f $dir.Name, `
            $situacao, (& $get 'jira'), (& $get 'categoria'), (& $get 'ambiente'), (& $get 'custo'), (& $get 'ia'), `
            (& $get 'data_abertura'), (& $get 'data_encerramento'), (& $get 'modelo')
        $linha -replace '\|\s+\|', '| - |'
    }
    $total = ($contagem.Values | Measure-Object -Sum).Sum
    $linhas.Add('# Índice de acionamentos')
    $linhas.Add('')
    $linhas.Add('> Gerado por `scripts/sincronizar-acionamentos.ps1`. Não edite à mão.')
    $linhas.Add('')
    $linhas.Add(('Total: {0} (abertos: {1}, encerrados: {2}, descartados: {3}, sem frontmatter: {4}).' -f $total, $contagem.aberto, $contagem.encerrado, $contagem.descartado, $contagem.outro))
    $linhas.Add('')
    $linhas.Add('| Acionamento | Situação | Jira | Categoria | Ambiente | Custo | IA | Abertura | Encerramento | Modelo |')
    $linhas.Add('|---|---|---|---|---|---|---|---|---|---|')
    foreach ($i in $itens) { $linhas.Add($i) }
    return (($linhas -join "`n") + "`n")
}

# --- Tokens dos templates 01-11 -----------------------------------------------------------------
# Relatório 09: obrigatório em todo acionamento, com ou sem atuação. "Em branco" é o modelo gerado pelo script quase intacto:
# um 09 recém-criado tem dezenas de "não identificado" visíveis (fora de comentários, script e style); um preenchido tem de 0 a 2.
$script:Limiar09EmBranco = 10
# A regra reprova o encerramento só para casos encerrados a partir desta data; antes disso é aviso (casos antigos).
$script:Vigencia09 = '2026-12-01'
function Get-Situacao09([string]$Html) {
    $visivel = [regex]::Replace($Html, '(?s)<!--.*?-->', '')
    $visivel = [regex]::Replace($visivel, '(?is)<(script|style)\b.*?</\1>', '')
    $pendentes = ([regex]::Matches($visivel, '(?i)não identificado')).Count
    $bootstrap = $visivel -match 'Acionamento iniciado\.'
    return [pscustomobject]@{ Pendentes = $pendentes; Bootstrap = $bootstrap; EmBranco = ($bootstrap -or $pendentes -ge $script:Limiar09EmBranco) }
}

# Decisões em aberto no 08 quando o topo diz HUMAN_ACTION_REQUIRED: NONE. Devolve a quantidade (0 = coerente).
# Não contam: 'não identificado', 'nenhum(a)', item riscado e item que começa por 'Decidido'.
function Get-DecisoesSemSinal([string]$Texto08) {
    $texto = $Texto08 -replace "`r`n", "`n"
    if ($texto -notmatch '(?im)^[ \t]*-[ \t]+HUMAN_ACTION_REQUIRED:[ \t]*NONE[ \t]*$') { return 0 }
    $secao = [regex]::Match($texto, '(?ms)^##[ \t]+Decis[õo]es humanas pendentes[^\n]*\n(?<corpo>.*?)(?=^##[ \t]|\z)')
    if (-not $secao.Success) { return 0 }
    $abertas = @([regex]::Matches($secao.Groups['corpo'].Value, '(?m)^[-*][ \t]+(?<v>\S.*)$') |
        Where-Object { $_.Groups['v'].Value -notmatch '(?i)^(\*\*)?(n[ãa]o identificad|n[ãa]o aplic[áa]vel|nenhum|decidid|~~)' })
    return $abertas.Count
}

# Texto do custo para leitura nos relatórios. O frontmatter continua com o valor sem acento.
function Get-CustoTexto([string]$Custo) {
    switch ($Custo) {
        'nao' { return 'não' }
        'a-definir' { return 'a definir' }
        'reducao' { return 'redução' }
        'nao-avaliado' { return 'não avaliado' }
        default { return $Custo }
    }
}

function New-TokensDeAcionamento([hashtable]$P) {
    $iaLista = @($P.IaLista)
    $semCusto = $P.Custo -eq 'nao'
    $reducao = $P.Custo -eq 'reducao'
    return @{
        ID = $P.Id; TOPICO = $P.TopicoSlug; JIRA = $P.Jira.ToUpperInvariant(); JIRA_SLUG = $P.JiraSlug; JIRA_URL = $P.JiraUrl
        JIRA_RELACIONADOS = (ConvertTo-ListaInline ($P.JiraRelacionados | ForEach-Object { $_.ToUpperInvariant() }))
        ACIONADO_POR = $P.AcionadoPor; RESPONSAVEL = $P.Responsavel; CATEGORIA = $P.Categoria; AMBIENTE = $P.Ambiente
        IA = (ConvertTo-ListaInline $iaLista); IA_PRIMEIRA = $(if ($iaLista.Count) { $iaLista[0] } else { 'nao-identificada' })
        CUSTO = $P.Custo; CUSTO_TEXTO = (Get-CustoTexto $P.Custo); DATA = $P.Data
        # 09
        TITLE = "$($P.TopicoSlug) - $($P.Jira.ToUpperInvariant())"; CATEGORY = $P.Categoria; SERVICE = $P.TopicoSlug; SYSTEM = 'não identificado'
        ENVIRONMENT = $P.Ambiente; PERIOD = $P.Data; OWNER = $P.Responsavel; ACIONAMENTO = $P.Id; ACTION_PATH = "acionamentos/$($P.Id)"
        STATUS = 'IN_PROGRESS'; STATUS_SUMMARY = $P.ResumoStatus; LAST_UPDATE = $P.Data
        STATUS_INTERNO = 'IN_PROGRESS'; FINAL_STATUS = 'IN_PROGRESS'; ENCERRAMENTO_APROVADO = 'NAO'; HUMAN_ACTION_REQUIRED = 'NONE'
        # 10 e 11
        DESCRICAO_RELATORIO = 'Relatório do acionamento DevOps'
        CUSTO_RESUMO = $(if ($semCusto) { 'Sem impacto de custo identificado.' } elseif ($reducao) { 'Redução de custo: preencher a economia (antes e depois, período e fonte).' } else { 'Custo a definir: preencher este relatório antes de criar ou contratar qualquer recurso.' })
        BANNER_CLASSE = $(if ($semCusto) { 'status-neutral' } else { 'status-warning' })
        APROVACAO_STATUS = $(if ($semCusto -or $reducao) { 'não necessária' } else { 'pendente' })
    }
}
