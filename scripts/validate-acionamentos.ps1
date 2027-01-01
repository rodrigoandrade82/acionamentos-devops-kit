<#
.SYNOPSIS
Validador normativo dos acionamentos (modelo 1: 01-07; modelo 2: 01-11).

.DESCRIPTION
Valida estrutura, frontmatter, allowlist de extensões, regras de custo/aprovação e de encerramento.
Saída: ERRORS/WARNINGS. Código de saída 1 se houver erro.
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$RootPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'acionamentos'),
    [string]$CasePath,
    [switch]$SummaryOnly
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

$erros = [System.Collections.Generic.List[string]]::new()
$avisos = [System.Collections.Generic.List[string]]::new()
function Add-Erro([string]$Caso, [string]$Msg) { [void]$erros.Add("${Caso}: $Msg") }
function Add-Aviso([string]$Caso, [string]$Msg) { [void]$avisos.Add("${Caso}: $Msg") }

$obrigatorios1 = @('01-problema.md', '02-contexto.md', '03-evidencias.md', '04-analise.md', '05-correcao-sugerida.md', '06-validacao.md', '07-retrospectiva.md')
$obrigatorios2 = $obrigatorios1 + @('08-retomada.md', '09-relatorio-inicio-fim.html', '10-relatorio-custos.html', '11-relatorio-gerencial.html')
$situacoes = @('aberto', 'encerrado', 'descartado')
$custos = @('nao', 'sim', 'a-definir', 'reducao', 'nao-avaliado')
$papeis = @('ceo', 'techleader', 'gerente-ti', 'devops')
$limiteCustoDevopsUsd = 25   # US$ por mês que o DevOps autoriza sem comprovante (AGENTS.md > Custos e aprovações)

if ($CasePath) { $casos = @(Get-Item -LiteralPath $CasePath) }
else {
    if (-not (Test-Path -LiteralPath $RootPath -PathType Container)) { throw "RootPath não existe: $RootPath" }
    $casos = @(Get-CasosDeAcionamento $RootPath)
}

foreach ($caso in $casos) {
    $nome = $caso.Name
    $antes = $erros.Count
    $saida = [System.Collections.Generic.List[string]]::new()
    if ($nome -notmatch $script:PadraoNomeDeCaso) { Add-Erro $nome 'nome fora do padrão AAAA-MM-DD_<topico>_<jira>' }
    if ($nome -match '\d{12}') { Add-Erro $nome 'nome com ID de conta (12 dígitos)' }

    $arquivos = @(Get-ChildItem -LiteralPath $caso.FullName -File -Force)
    foreach ($a in $arquivos) {
        if ($a.Name -cne $a.Name.ToLowerInvariant()) { Add-Erro $nome "nome de arquivo com maiúscula: $($a.Name) (use minúsculas)" }
    }
    $presentes = @($arquivos | ForEach-Object { $_.Name.ToLowerInvariant() })

    # Numeração: 01 a 11 são reservados aos arquivos canônicos; os extras usam 12 ou mais, sem repetir prefixo.
    $prefixosUsados = @{}
    foreach ($a in $arquivos) {
        $minusculo = $a.Name.ToLowerInvariant()
        $m = [regex]::Match($minusculo, '^(\d{2})-')
        if (-not $m.Success) { continue }
        $prefixo = $m.Groups[1].Value
        if ([int]$prefixo -le 11 -and $script:NomesCanonicos -notcontains $minusculo) {
            Add-Erro $nome "arquivo numerado fora do padrão: $($a.Name) (01 a 11 são reservados aos arquivos canônicos; use 12 ou mais)"
        }
        if ($prefixosUsados.ContainsKey($prefixo)) { Add-Erro $nome "prefixo numérico repetido: $prefixo ($($prefixosUsados[$prefixo]) e $($a.Name))" }
        else { $prefixosUsados[$prefixo] = $a.Name }
    }

    $problema = Join-Path $caso.FullName '01-problema.md'
    $fm = Get-Frontmatter $problema
    if (-not $fm.Existe) { Add-Erro $nome '01-problema.md sem frontmatter'; continue }
    $c = $fm.Campos
    $modelo = if ($c.Contains('modelo')) { [string]$c['modelo'] } else { '' }
    if ($modelo -notin @('1', '2')) { Add-Erro $nome "modelo inválido ('$modelo'): use 1 ou 2"; continue }
    if (-not $c.Contains('id') -or $c['id'] -ne $nome) { Add-Erro $nome 'frontmatter: id diferente do nome da pasta' }
    $situacao = if ($c.Contains('situacao')) { [string]$c['situacao'] } else { '' }
    if ($situacao -notin $situacoes) { Add-Erro $nome "frontmatter: situacao inválida ('$situacao')" }
    if ($c.Contains('custo') -and ([string]$c['custo']) -notin $custos) { Add-Erro $nome "frontmatter: custo inválido ('$($c['custo'])')" }

    $obrigatorios = if ($modelo -eq '2') { $obrigatorios2 } else { $obrigatorios1 }
    foreach ($f in $obrigatorios) {
        $alternativa = if ($f -eq '04-analise.md' -and $modelo -eq '1') { '04-analise-ia.md' } else { $null }
        if ($presentes -notcontains $f -and -not ($alternativa -and $presentes -contains $alternativa)) { Add-Erro $nome "arquivo obrigatório ausente: $f" }
    }

    # Arquivos soltos na raiz (allowlist)
    foreach ($a in $arquivos) {
        if ($script:ExtRaiz -notcontains $a.Extension.ToLowerInvariant()) { Add-Erro $nome "extensão não permitida na raiz: $($a.Name)" }
    }

    # Pastas na raiz do caso: só anexos/ e relatorios/
    foreach ($d in Get-ChildItem -LiteralPath $caso.FullName -Directory -Force) {
        if ($script:PastasRaizPermitidas -notcontains $d.Name) { Add-Erro $nome "pasta não permitida na raiz: $($d.Name)/ (use anexos/ ou relatorios/)" }
    }

    # relatorios/: HTML de apoio do caso (um nível, só .html, nomes em minúsculas)
    $arquivosRelatorios = @()
    $dirRelatorios = Join-Path $caso.FullName 'relatorios'
    if (Test-Path -LiteralPath $dirRelatorios -PathType Container) {
        $arquivosRelatorios = @(Get-ChildItem -LiteralPath $dirRelatorios -File -Recurse -Force)
        foreach ($f in $arquivosRelatorios) {
            $rel = ('relatorios/' + $f.FullName.Substring($dirRelatorios.Length).TrimStart('\', '/')).Replace('\', '/')
            $classe = Get-ClasseDeArquivo $rel
            if ($classe.Classe -ne 'manter') { Add-Erro $nome "$rel - $($classe.Motivo)" }
            if ($f.Name -cne $f.Name.ToLowerInvariant()) { Add-Erro $nome "nome de arquivo com maiúscula: $rel (use minúsculas)" }
            if ($f.Length -gt 10MB) { Add-Erro $nome "$rel - acima de 10 MiB" }
            elseif ($f.Length -gt 1MB) { Add-Aviso $nome "$rel - acima de 1 MiB; justificar em 03-evidencias.md" }
        }
    }

    # anexos/
    $anexos = Join-Path $caso.FullName 'anexos'
    if (Test-Path -LiteralPath $anexos -PathType Container) {
        foreach ($item in Get-ChildItem -LiteralPath $anexos -Force) {
            if ($item.PSIsContainer) { if ($script:PastasAnexoPermitidas -notcontains $item.Name) { Add-Erro $nome "pasta não permitida em anexos/: $($item.Name)" } }
            elseif ($item.Name -ne '.gitkeep') { Add-Erro $nome "arquivo solto em anexos/: $($item.Name)" }
        }
        foreach ($sub in 'evidencias', 'aprovacao') {
            $dir = Join-Path $anexos $sub
            if (-not (Test-Path -LiteralPath $dir -PathType Container)) { continue }
            $contador = 0
            foreach ($f in Get-ChildItem -LiteralPath $dir -File -Recurse -Force) {
                $rel = ('anexos/' + $sub + '/' + $f.FullName.Substring($dir.Length).TrimStart('\', '/')).Replace('\', '/')
                $classe = Get-ClasseDeArquivo $rel
                if ($classe.Classe -ne 'manter') { Add-Erro $nome "$rel — $($classe.Motivo)" }
                elseif ($f.Extension -ieq '.md') { $contador++ }
                if ($f.Length -gt 10MB) { Add-Erro $nome "$rel — acima de 10 MiB" }
                elseif ($f.Length -gt 1MB) { Add-Aviso $nome "$rel — acima de 1 MiB; justificar em 03-evidencias.md" }
            }
            if ($contador -gt 100) { Add-Aviso $nome "anexos/$sub com $contador arquivos .md (revisão recomendada)" }
        }
    }

    # Conteúdo: tokens não resolvidos e segredos nos documentos
    $documentos = @($arquivos | Where-Object { $_.Extension -in '.md', '.html' }) + @($arquivosRelatorios | Where-Object { $_.Extension -eq '.html' })
    foreach ($d in $documentos) {
        $texto = Read-TextoUtf8 $d.FullName
        # tokens de template só fazem sentido em acionamentos gerados pelo script (modelo 2)
        if ($modelo -eq '2' -and $texto -match '\{\{[A-Z0-9_]+\}\}') { Add-Erro $nome "token não resolvido em $($d.Name)" }
        $achados = @(Find-Segredos $texto)
        if ($achados.Count) { Add-Erro $nome "possível segredo em $($d.Name) (tipos: $((@($achados | ForEach-Object { $_.Nome } | Select-Object -Unique)) -join ', '); valores não exibidos)" }
    }

    if ($modelo -eq '2') {
        if (-not $c.Contains('jira') -or -not (Test-ChaveJira ([string]$c['jira']))) { Add-Erro $nome 'frontmatter: jira ausente ou inválido' }
        foreach ($k in 'acionado_por', 'responsavel') { if (-not $c.Contains($k) -or [string]::IsNullOrWhiteSpace([string]$c[$k])) { Add-Erro $nome "frontmatter: $k vazio" } }
        foreach ($k in 'acionado_por', 'responsavel', 'jira_url') { if ($c.Contains($k) -and (Test-ValorPlaceholder ([string]$c[$k]))) { Add-Erro $nome "frontmatter: $k com placeholder ('$($c[$k])'); informe o valor real" } }
        foreach ($i in @(if ($c.Contains('ia')) { $c['ia'] } else { @() })) { if (Test-ValorPlaceholder ([string]$i)) { Add-Erro $nome "frontmatter: ia com placeholder ('$i'); informe a ferramenta real" } }
        $analise = Join-Path $caso.FullName '04-analise.md'
        $temAnalise = $false
        if (Test-Path -LiteralPath $analise) { $t4 = Read-TextoUtf8 $analise; $temAnalise = (([regex]::Matches($t4, 'Não identificado')).Count -lt 8) }
        $ia = @(if ($c.Contains('ia')) { $c['ia'] } else { @() })
        if ($temAnalise -and ($ia.Count -eq 0 -or ($ia.Count -eq 1 -and $ia[0] -eq 'nao-identificada'))) { Add-Erro $nome '04-analise.md tem conteúdo, mas nenhuma IA/autoria foi registrada em frontmatter.ia' }

        $custo = if ($c.Contains('custo')) { [string]$c['custo'] } else { '' }
        # Comentários HTML são instruções de preenchimento e podem citar os marcadores; ignore-os.
        $t10 = if (Test-Path -LiteralPath (Join-Path $caso.FullName '10-relatorio-custos.html')) { [regex]::Replace((Read-TextoUtf8 (Join-Path $caso.FullName '10-relatorio-custos.html')), '(?s)<!--.*?-->', '') } else { '' }
        $t11 = if (Test-Path -LiteralPath (Join-Path $caso.FullName '11-relatorio-gerencial.html')) { [regex]::Replace((Read-TextoUtf8 (Join-Path $caso.FullName '11-relatorio-gerencial.html')), '(?s)<!--.*?-->', '') } else { '' }
        if ($custo -in 'sim', 'a-definir', 'reducao') {
            if ($t10 -match '\[\[PREENCHER\]\]' -and $custo -eq 'sim') { Add-Erro $nome '10-relatorio-custos.html com campos [[PREENCHER]] e custo: sim' }
            if ($t11 -match '\[\[PREENCHER\]\]' -and $custo -eq 'sim') { Add-Erro $nome '11-relatorio-gerencial.html com campos [[PREENCHER]] e custo: sim' }
            # reducao: o caso diminui um custo recorrente e não cria recurso, então não exige aprovação de gasto; os relatórios
            # 10 e 11 documentam a economia. Placeholder é aviso enquanto o caso está aberto e erro quando encerrado.
            if ($custo -eq 'reducao') {
                foreach ($par in @(@('10-relatorio-custos.html', $t10), @('11-relatorio-gerencial.html', $t11))) {
                    if ($par[1] -match '\[\[PREENCHER\]\]') {
                        if ($situacao -eq 'encerrado') { Add-Erro $nome "$($par[0]) com campos [[PREENCHER]] e custo: reducao em caso encerrado" }
                        else { Add-Aviso $nome "$($par[0]) ainda com campos [[PREENCHER]]; preencha a economia (custo: reducao)" }
                    }
                }
            }
            if ($t10 -match 'Sem impacto de custo identificado' -or $t11 -match 'Sem impacto de custo identificado') { Add-Erro $nome "10/11 declaram 'sem impacto de custo', mas frontmatter diz custo: $custo" }
            if ($custo -eq 'a-definir') { Add-Aviso $nome 'custo ainda a-definir: decida antes de qualquer criação de recurso' }
        }
        if ($custo -eq 'sim') {
            $dirAprov = Join-Path $caso.FullName 'anexos/aprovacao'
            $comprovantes = @(if (Test-Path -LiteralPath $dirAprov) { Get-ChildItem -LiteralPath $dirAprov -File | Where-Object { $_.Name -match '^aprovacao-(ceo|techleader|gerente-ti)(-\d+)?\.(png|jpe?g|pdf)$' } })
            $aprov = @(if ($c.Contains('aprovacoes')) { $c['aprovacoes'] } else { @() })
            # Só devops: vale até o limite, sem comprovante, com o valor no frontmatter e a autorização registrada no 08.
            $soDevops = ($aprov.Count -gt 0) -and (@($aprov | Where-Object { $_ -ne 'devops' }).Count -eq 0)
            if ($soDevops) {
                $valorUsd = 0.0
                $temValor = $c.Contains('custo_mensal_usd') -and [double]::TryParse([string]$c['custo_mensal_usd'], [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$valorUsd)
                if (-not $temValor -or $valorUsd -le 0) { Add-Erro $nome 'aprovacoes: devops exige custo_mensal_usd (número maior que zero, US$ por mês, com ponto decimal) no frontmatter' }
                elseif ($valorUsd -gt $limiteCustoDevopsUsd) { Add-Erro $nome ('custo_mensal_usd ' + $valorUsd + ' acima do limite do DevOps (US$ ' + $limiteCustoDevopsUsd + ' por mês): exige comprovante de Tech Leader, Gerente de Tecnologia ou CEO em aprovacoes') }
                $r08custo = Join-Path $caso.FullName '08-retomada.md'
                if (-not (Test-Path -LiteralPath $r08custo) -or ((Read-TextoUtf8 $r08custo) -notmatch 'Autorização de custo \(DevOps\):\s*\S+')) { Add-Erro $nome 'aprovacoes: devops exige no 08-retomada.md a linha "Autorização de custo (DevOps): <nome>, <data>, US$ <valor>/mês"' }
            }
            elseif ($comprovantes.Count -eq 0) { Add-Erro $nome 'custo: sim exige comprovante em anexos/aprovacao/ (aprovacao-ceo|techleader|gerente-ti.<png|jpg|jpeg|pdf>) ou aprovacoes: [devops] com custo_mensal_usd até 25' }
            if ($aprov.Count -eq 0) { Add-Erro $nome 'custo: sim exige frontmatter.aprovacoes (ceo, techleader, gerente-ti ou devops até US$ 25 por mês)' }
            foreach ($p in $aprov) { if ($p -notin $papeis) { Add-Erro $nome "aprovacoes: papel inválido '$p'" } }
        }
        if ($c.Contains('retencao') -and $c['retencao'] -eq 'estendida') {
            $r08 = Join-Path $caso.FullName '08-retomada.md'
            if (-not (Test-Path -LiteralPath $r08) -or ((Read-TextoUtf8 $r08) -notmatch 'Motivo da retenção estendida[^:\n]*:\s*(?!não aplicável|nao aplicavel|não identificado)\S+')) { Add-Erro $nome 'retencao: estendida exige o motivo no 08-retomada.md' }
        }
        # Casos parecidos: a busca na base e nos casos antigos vem antes da correção (AGENTS.md). Só aviso, em caso
        # encerrado ou aberto há 2 dias ou mais.
        $abertura = [datetime]::MinValue
        $antigo = $c.Contains('data_abertura') -and [datetime]::TryParseExact([string]$c['data_abertura'], 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture, 'None', [ref]$abertura) -and ((Get-Date).Date - $abertura).Days -ge 2
        if ($situacao -eq 'encerrado' -or ($situacao -eq 'aberto' -and $antigo)) {
            $secao = if (Test-Path -LiteralPath $analise) { [regex]::Match((Read-TextoUtf8 $analise), '(?ms)^## Casos parecidos[ \t]*\r?\n(?<corpo>.*?)(?=^## |\z)') }
            if (-not $secao -or -not $secao.Success -or [string]::IsNullOrWhiteSpace($secao.Groups['corpo'].Value) -or $secao.Groups['corpo'].Value -match '(?i)não identificado') {
                Add-Aviso $nome "04-analise.md sem a seção 'Casos parecidos' preenchida; registre o que foi buscado e encontrado na base-conhecimento e nos casos antigos"
            }
        }
        # HUMAN_ACTION_REQUIRED: NONE com decisão em aberto engana quem lê só o topo do 08. Só aviso, só em caso aberto.
        $p08Har = Join-Path $caso.FullName '08-retomada.md'
        if ($situacao -eq 'aberto' -and (Test-Path -LiteralPath $p08Har)) {
            $abertas = Get-DecisoesSemSinal (Read-TextoUtf8 $p08Har)
            if ($abertas) { Add-Aviso $nome "08-retomada.md com HUMAN_ACTION_REQUIRED: NONE e $abertas item(ns) em 'Decisões humanas pendentes'; diga no campo o que se espera e de quem, ou feche o item" }
        }
        # Relatório 09: obrigatório com ou sem atuação. Registra o que foi recebido (Jira ou problema), o que foi analisado e o que
        # foi feito (Infra/DevOps ou DEV). Em branco reprova o encerramento (a partir da vigência) e avisa em caso aberto há 2 dias ou mais.
        $p09 = Join-Path $caso.FullName '09-relatorio-inicio-fim.html'
        if (Test-Path -LiteralPath $p09) {
            $s09 = Get-Situacao09 (Read-TextoUtf8 $p09)
            if ($s09.EmBranco) {
                $cultura = [System.Globalization.CultureInfo]::InvariantCulture
                $detalhe09 = if ($s09.Bootstrap) { 'ainda com o texto de abertura' } else { "$($s09.Pendentes) campos 'não identificado'" }
                $oque09 = 'registre o que foi recebido (Jira ou problema), o que foi analisado e o que foi feito (Infra/DevOps ou DEV)'
                if ($situacao -eq 'encerrado') {
                    $enc = [datetime]::MinValue
                    $temData = $c.Contains('data_encerramento') -and [datetime]::TryParseExact([string]$c['data_encerramento'], 'yyyy-MM-dd', $cultura, 'None', [ref]$enc)
                    if (-not $temData -or $enc -ge [datetime]::ParseExact($script:Vigencia09, 'yyyy-MM-dd', $cultura)) { Add-Erro $nome "09-relatorio-inicio-fim.html em branco ($detalhe09) em caso encerrado; $oque09" }
                    else { Add-Aviso $nome "09-relatorio-inicio-fim.html em branco ($detalhe09); caso encerrado antes de $($script:Vigencia09), preencha ao reabrir" }
                }
                elseif ($situacao -eq 'aberto') {
                    $aberto = [datetime]::MinValue
                    if ($c.Contains('data_abertura') -and [datetime]::TryParseExact([string]$c['data_abertura'], 'yyyy-MM-dd', $cultura, 'None', [ref]$aberto)) {
                        $dias = ((Get-Date).Date - $aberto).Days
                        if ($dias -ge 2) { Add-Aviso $nome "09-relatorio-inicio-fim.html em branco ($detalhe09) há $dias dias; $oque09" }
                    }
                }
            }
        }
        if ($situacao -eq 'encerrado') {
            if (-not $c.Contains('data_encerramento') -or [string]::IsNullOrWhiteSpace([string]$c['data_encerramento'])) { Add-Erro $nome 'encerrado exige data_encerramento no frontmatter' }
            $r08 = Join-Path $caso.FullName '08-retomada.md'
            if (-not (Test-Path -LiteralPath $r08) -or ((Read-TextoUtf8 $r08) -notmatch '(?m)ENCERRAMENTO_APROVADO:\s*SIM')) { Add-Erro $nome 'encerrado exige ENCERRAMENTO_APROVADO: SIM no 08-retomada.md' }
            $r09 = Join-Path $caso.FullName '09-relatorio-inicio-fim.html'
            if (-not (Test-Path -LiteralPath $r09) -or ((Read-TextoUtf8 $r09) -notmatch '(?mi)^\s*FINAL_STATUS\s*:\s*(RESOLVED|PARTIAL_WITH_FOLLOWUPS|COMPLETED_WITH_DEFERRED_ITEMS|SUPERSEDED|NO_ACTION_REQUIRED)\b')) { Add-Erro $nome 'encerrado exige FINAL_STATUS válido no 09-relatorio-inicio-fim.html' }
            $r01 = (Get-Frontmatter $problema).Campos
            if ($r01.Contains('monitoramento') -and $r01['monitoramento'] -eq 'sim') { Add-Erro $nome 'encerrado com monitoramento: sim; encerre o monitoramento ou registre a decisão humana' }
            # Promoção à base-conhecimento: só avisa. A decisão e o PR continuam humanos (docs/promocao-base-conhecimento.md).
            $promocao = Get-DecisaoPromocao $caso.FullName
            if ($promocao.Decisao -eq 'indefinida') { Add-Aviso $nome 'encerrado sem decisão sobre a base-conhecimento: marque Sim ou Não em 07-retrospectiva.md ("Deve virar entrada na base-conhecimento?")' }
            elseif ($promocao.Decisao -eq 'sim' -and -not $promocao.Promovido) { Add-Aviso $nome "07 marca promoção à base-conhecimento, mas o 08 não registra 'Promovido à base: base-conhecimento/<caminho>'" }
        }
    }

    $status = if ($erros.Count -gt $antes) { 'FAIL' } else { 'PASS' }
    if (-not $SummaryOnly) { Write-Output "$($caso.FullName): modelo=$modelo; situacao=$situacao; VALIDATION_RESULT=$status" }
}

Write-Output "CASOS_ANALISADOS: $($casos.Count)"
Write-Output "ERRORS: $($erros.Count)"
Write-Output "WARNINGS: $($avisos.Count)"
if (-not $SummaryOnly) {
    $erros | ForEach-Object { Write-Output "ERROR: $_" }
    $avisos | ForEach-Object { Write-Output "WARNING: $_" }
}
else {
    $erros | Select-Object -First 30 | ForEach-Object { Write-Output "ERROR: $_" }
}
if ($erros.Count) { exit 1 }
exit 0
