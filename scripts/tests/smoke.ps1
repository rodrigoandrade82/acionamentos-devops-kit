<#
.SYNOPSIS
Teste de fumaça dos scripts: cria acionamentos em pasta temporária e confere validação, higiene e encerramento.

.EXAMPLE
.\scripts\tests\smoke.ps1
#>
#Requires -Version 7.0
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$scripts = Split-Path -Parent $PSScriptRoot
. (Join-Path $scripts 'lib/comum.ps1')

$falhas = [System.Collections.Generic.List[string]]::new()
$passos = 0
function Confirmar([bool]$Condicao, [string]$Mensagem) {
    $script:passos++
    if ($Condicao) { Write-Output "ok    $Mensagem" } else { [void]$falhas.Add($Mensagem); Write-Output "FALHA $Mensagem" }
}
function Rodar([string]$Script, [string[]]$Argumentos) {
    $saida = & pwsh -NoProfile -File (Join-Path $scripts $Script) @Argumentos 2>&1 | Out-String
    return @{ Codigo = $LASTEXITCODE; Saida = $saida }
}

$base = Join-Path ([System.IO.Path]::GetTempPath()) ("acionamentos-kit-smoke-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
$repo = Join-Path $base 'repo'
$aci = Join-Path $repo 'acionamentos'
$quar = Join-Path $base 'quarentena'
New-Item -ItemType Directory -Path $aci -Force | Out-Null
try {
    # 1) criação e validação (custo nao)
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'Ops 100', '-Jira', 'OPS-101', '-Categoria', 'investigacao', '-Ambiente', 'dev', '-Ia', 'codex,claude', '-Custo', 'nao', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', '2026-11-02')
    Confirmar ($r.Codigo -eq 0) 'criar-acionamento cria o caso'
    $id = '2026-11-02_ops-100_ops-101'
    $dir = Join-Path $aci $id
    Confirmar ((Get-ChildItem $dir -File).Count -eq 11) 'o caso tem os 11 arquivos'
    $r = Rodar 'validate-acionamentos.ps1' @('-RootPath', $aci)
    Confirmar ($r.Codigo -eq 0) 'validador aprova caso recém-criado com custo nao'

    # 1b) valores de exemplo (<solicitante>) não podem virar frontmatter nem nome de pasta
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'teste-placeholder', '-Jira', 'DEMO-901', '-AcionadoPor', '<solicitante>', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', '2026-11-02')
    Confirmar ($r.Codigo -ne 0 -and $r.Saida -match 'placeholder' -and -not (Test-Path (Join-Path $aci '2026-11-02_teste-placeholder_demo-901'))) 'criar recusa -AcionadoPor com placeholder e não cria a pasta'
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', '<topico>', '-Jira', 'DEMO-902', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', '2026-11-02')
    Confirmar ($r.Codigo -ne 0 -and $r.Saida -match 'placeholder') 'criar recusa -Topico com placeholder'
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'teste-ok', '-Jira', 'DEMO-903', '-AcionadoPor', 'Maria da Silva', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', '2026-11-02')
    Confirmar ($r.Codigo -eq 0) 'criar aceita nome real com espaços'
    Remove-Item -LiteralPath (Join-Path $aci '2026-11-02_teste-ok_demo-903') -Recurse -Force
    $r = Rodar 'reabrir-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Motivo', 'teste', '-AcionadoPor', '<solicitante>', '-WhatIf')
    Confirmar ($r.Codigo -ne 0 -and $r.Saida -match 'placeholder') 'reabrir recusa -AcionadoPor com placeholder'
    $p01Ph = Join-Path $dir '01-problema.md'
    Set-CampoFrontmatter $p01Ph 'acionado_por' '<solicitante>'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'acionado_por com placeholder') 'validador reprova placeholder no frontmatter'
    Set-CampoFrontmatter $p01Ph 'acionado_por' 'Teste'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 0) 'validador volta a aprovar com o valor real'

    # 1c) custo: reducao (diminui custo recorrente; sem aprovação de gasto)
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'reducao-teste', '-Jira', 'DEMO-910', '-Custo', 'reducao', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', '2026-11-03')
    $dirRed = Join-Path $aci '2026-11-03_reducao-teste_demo-910'
    Confirmar ($r.Codigo -eq 0 -and (Get-Frontmatter (Join-Path $dirRed '01-problema.md')).Campos['custo'] -eq 'reducao') 'criar aceita -Custo reducao'
    $h10 = Read-TextoUtf8 (Join-Path $dirRed '10-relatorio-custos.html'); $h11 = Read-TextoUtf8 (Join-Path $dirRed '11-relatorio-gerencial.html')
    Confirmar ($h10 -match 'Custo: redução<' -and $h10 -match '>redução</span>' -and $h11 -match '>redução</span>' -and "$h10$h11" -notmatch '>reducao<|CUSTO_TEXTO') '10 e 11 mostram o custo com acento'
    Confirmar ($h11 -match 'Aprovação: não necessária' -and $h10 -match 'preencher a economia') 'reducao não pede aprovação de gasto no 11'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dirRed)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'WARNING:.*PREENCHER.*reducao') 'reducao com 10 e 11 por preencher só avisa enquanto o caso está aberto'
    Set-CampoFrontmatter (Join-Path $dirRed '01-problema.md') 'situacao' 'encerrado'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dirRed)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'ERROR:.*PREENCHER.*custo: reducao em caso encerrado') 'reducao com 10 e 11 por preencher reprova caso encerrado'
    Set-CampoFrontmatter (Join-Path $dirRed '01-problema.md') 'situacao' 'aberto'
    foreach ($nomeRel in '10-relatorio-custos.html', '11-relatorio-gerencial.html') { $pr = Join-Path $dirRed $nomeRel; Write-TextoUtf8 $pr ((Read-TextoUtf8 $pr).Replace('[[PREENCHER]]', 'preenchido')) }
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dirRed)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -notmatch 'comprovante|aprovacoes') 'reducao preenchido não exige comprovante nem aprovacoes'
    $p10r = Join-Path $dirRed '10-relatorio-custos.html'
    $o10 = Read-TextoUtf8 $p10r
    Write-TextoUtf8 $p10r ($o10 + "`n<p>Sem impacto de custo identificado</p>`n")
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dirRed)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'sem impacto de custo') 'reducao reprova 10 e 11 que declaram sem impacto de custo'
    Write-TextoUtf8 $p10r $o10
    $r = Rodar 'gerar-relatorios.ps1' @('-RootPath', $aci, '-Saida', (Join-Path $base 'relatorios-reducao'), '-Mes', '2026-11')
    $mdRed = Join-Path $base 'relatorios-reducao/relatorio-2026-11.md'
    Confirmar ($r.Codigo -eq 0 -and (Test-Path $mdRed) -and [System.IO.File]::ReadAllText($mdRed) -match 'Com redução de custo.*:\*\* 1') 'relatório mensal conta os casos com custo reducao à parte'
    Remove-Item -LiteralPath $dirRed -Recurse -Force

    # 2) custo a-definir passa com aviso; custo sim sem aprovação falha
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'demo-201', '-Jira', 'DEMO-236', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', '2026-11-02')
    $dir2 = Join-Path $aci '2026-11-02_demo-201_demo-236'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'custo ainda a-definir') 'custo a-definir passa com aviso'
    Set-CampoFrontmatter (Join-Path $dir2 '01-problema.md') 'custo' 'sim'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'custo: sim') 'custo sim sem aprovação nem relatórios falha'

    # 2a) DevOps autoriza até US$ 25 por mês, sem comprovante, com o valor no frontmatter e o registro no 08
    foreach ($nomeRel in '10-relatorio-custos.html', '11-relatorio-gerencial.html') { $pr = Join-Path $dir2 $nomeRel; Write-TextoUtf8 $pr ((Read-TextoUtf8 $pr).Replace('[[PREENCHER]]', 'preenchido')) }
    $p01c = Join-Path $dir2 '01-problema.md'
    $p08c = Join-Path $dir2 '08-retomada.md'
    Set-CampoFrontmatter $p01c 'aprovacoes' '[devops]'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'devops exige custo_mensal_usd') 'devops sem custo_mensal_usd falha'
    Set-CampoFrontmatter $p01c 'custo_mensal_usd' '3.74'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'Autorização de custo \(DevOps\)') 'devops sem a linha de autorização no 08 falha'
    Write-TextoUtf8 $p08c ((Read-TextoUtf8 $p08c) + "`nAutorização de custo (DevOps): Teste, 2026-12-17, US$ 3.74/mês`n")
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -notmatch '(?m)^ERROR:') 'devops até o limite, com valor e registro no 08, aprova sem comprovante'
    Set-CampoFrontmatter $p01c 'custo_mensal_usd' '25'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 0) 'devops exatamente no limite de US$ 25 aprova'
    Set-CampoFrontmatter $p01c 'custo_mensal_usd' '25.01'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'acima do limite do DevOps') 'devops acima de US$ 25 por mês falha'
    Set-CampoFrontmatter $p01c 'aprovacoes' '[ceo]'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'exige comprovante') 'ceo sem comprovante continua falhando'
    Set-CampoFrontmatter $p01c 'aprovacoes' '[devops, ceo]'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir2)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'exige comprovante') 'devops junto com outro papel exige o comprovante'

    # 2c) relatório 09 obrigatório: em branco avisa em caso aberto há 2 dias ou mais e reprova o encerramento (a partir da vigência)
    function Preencher09([string]$Caminho) {
        $texto = [regex]::Replace((Read-TextoUtf8 $Caminho), '(?i)não identificado', 'registrado')
        Write-TextoUtf8 $Caminho $texto.Replace('Acionamento iniciado.', 'Analise concluida.')
    }
    $hoje = Get-Date -Format 'yyyy-MM-dd'
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'nove-teste', '-Jira', 'DEMO-930', '-Custo', 'nao', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', $hoje)
    $dir9 = Join-Path $aci "${hoje}_nove-teste_demo-930"
    $p019 = Join-Path $dir9 '01-problema.md'
    $p099 = Join-Path $dir9 '09-relatorio-inicio-fim.html'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -notmatch '09-relatorio-inicio-fim\.html em branco') '09 em branco não avisa no dia da abertura'
    Set-CampoFrontmatter $p019 'data_abertura' '2026-11-02'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'WARNING:.*09-relatorio-inicio-fim\.html em branco.*há \d+ dias') '09 em branco avisa em caso aberto há 2 dias ou mais'
    Set-CampoFrontmatter $p019 'situacao' 'encerrado'
    Set-CampoFrontmatter $p019 'data_encerramento' '2026-12-05'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'ERROR:.*09-relatorio-inicio-fim\.html em branco.*em caso encerrado') '09 em branco reprova o caso encerrado a partir da vigência'
    Set-CampoFrontmatter $p019 'data_encerramento' '2026-11-20'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Saida -match 'WARNING:.*09-relatorio-inicio-fim\.html em branco.*antes de 2026-12-01' -and $r.Saida -notmatch 'ERROR:.*09-relatorio-inicio-fim\.html em branco') '09 em branco só avisa em caso encerrado antes da vigência'
    Set-CampoFrontmatter $p019 'data_encerramento' '2026-12-05'
    Preencher09 $p099
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Saida -notmatch '09-relatorio-inicio-fim\.html em branco') '09 preenchido não gera aviso nem erro'
    Confirmar ($r.Saida -match 'WARNING:.*Casos parecidos') 'caso sem a busca de casos parecidos gera aviso'
    $p049 = Join-Path $dir9 '04-analise.md'
    $o049 = Read-TextoUtf8 $p049
    Write-TextoUtf8 $p049 ([regex]::Replace($o049, '(?ms)(^## Casos parecidos.*?)(?=^## )', { param($m) $m.Value -replace 'não identificado', 'nada parecido' }))
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Saida -notmatch 'Casos parecidos') 'busca registrada não gera aviso'
    Write-TextoUtf8 $p049 $o049
    Set-CampoFrontmatter $p019 'situacao' 'aberto'
    Set-CampoFrontmatter $p019 'data_abertura' $hoje
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Saida -notmatch 'Casos parecidos') 'caso aberto hoje ainda não avisa sobre casos parecidos'
    Set-CampoFrontmatter $p019 'situacao' 'encerrado'
    Write-TextoUtf8 $p099 ((Read-TextoUtf8 $p099) + "`n<!-- " + ('não identificado ' * 20) + " -->`n")
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir9)
    Confirmar ($r.Saida -notmatch '09-relatorio-inicio-fim\.html em branco') 'não identificado dentro de comentário HTML não conta'
    Remove-Item -LiteralPath $dir9 -Recurse -Force

    # 2d) HUMAN_ACTION_REQUIRED: NONE com decisão em aberto avisa; sem item, com item fechado ou com o campo preenchido não avisa
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'har-teste', '-Jira', 'DEMO-931', '-Custo', 'nao', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', (Get-Date -Format 'yyyy-MM-dd'))
    $dirHar = Join-Path $aci "$(Get-Date -Format 'yyyy-MM-dd')_har-teste_demo-931"
    $p08h = Join-Path $dirHar '08-retomada.md'
    $base08 = (Read-TextoUtf8 $p08h) -replace "`r`n", "`n"
    function Gravar08([string]$Item, [string]$Campo = 'NONE') {
        $t = [regex]::Replace($base08, '(?ms)(^## Decis.es humanas pendentes\n.*?)^- [^\n]*$', "`${1}- $Item")
        Write-TextoUtf8 $p08h ($t.Replace('HUMAN_ACTION_REQUIRED: NONE', "HUMAN_ACTION_REQUIRED: $Campo"))
        return Rodar 'validate-acionamentos.ps1' @('-CasePath', $dirHar)
    }
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dirHar)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -notmatch 'HUMAN_ACTION_REQUIRED') 'caso recém-criado não avisa sobre HUMAN_ACTION_REQUIRED'
    $r = Gravar08 'Definir o custo.'
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'WARNING:.*HUMAN_ACTION_REQUIRED: NONE e 1 item') 'NONE com decisão em aberto avisa sem reprovar'
    foreach ($fechado in @('Nenhuma.', '~~Definir o custo.~~ (feito)', '**Decidido em 2026-12-04:** manter.')) {
        $r = Gravar08 $fechado
        Confirmar ($r.Saida -notmatch 'HUMAN_ACTION_REQUIRED') "item fechado não avisa: $($fechado.Substring(0, 6))"
    }
    $r = Gravar08 'Definir o custo.' 'definir o custo (responsável)'
    Confirmar ($r.Saida -notmatch 'HUMAN_ACTION_REQUIRED') 'campo preenchido não avisa'
    Remove-Item -LiteralPath $dirHar -Recurse -Force

    # 3) modelo 2 duplicado reprovado
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'Ops 100', '-Jira', 'OPS-101', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', $aci, '-Data', '2026-11-02')
    Confirmar ($r.Codigo -ne 0) 'criar-acionamento recusa pasta já existente'
    $r = Rodar 'criar-acionamento.ps1' @('-Topico', 'x', '-Jira', 'erro-pipeline', '-RootPath', $aci)
    Confirmar ($r.Codigo -ne 0) 'criar-acionamento recusa -Jira que não é chave do Jira'

    # 3b) numeração dos arquivos: 01 a 11 são canônicos; extras usam 12 ou mais, sem repetir
    Set-Content -LiteralPath (Join-Path $dir '05-diagnostico.md') -Value '# diagnostico' -Encoding UTF8
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'fora do padrão') 'validador reprova arquivo extra numerado de 01 a 11'
    Remove-Item (Join-Path $dir '05-diagnostico.md')
    Set-Content -LiteralPath (Join-Path $dir '12-diagnostico.md') -Value '# diagnostico' -Encoding UTF8
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 0) 'validador aceita arquivo extra numerado a partir de 12'
    Set-Content -LiteralPath (Join-Path $dir '12-outro.md') -Value '# outro' -Encoding UTF8
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'prefixo numérico repetido') 'validador reprova prefixo numérico repetido'
    Remove-Item (Join-Path $dir '12-diagnostico.md'), (Join-Path $dir '12-outro.md')

    # 3c) relatorios/: HTML de apoio em subpasta própria (um nível, só .html)
    $rel = Join-Path $dir 'relatorios'
    New-Item -ItemType Directory -Path $rel -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $rel 'diario-2026-11-03.html') -Value '<!doctype html><title>x</title>' -Encoding UTF8
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 0) 'validador aceita .html em relatorios/'
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene aceita .html em relatorios/'
    Set-Content -LiteralPath (Join-Path $rel 'nota.md') -Value '# nota' -Encoding UTF8
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'relatorios/nota\.md') 'validador reprova .md em relatorios/ (Markdown fica em anexos/evidencias)'
    Remove-Item (Join-Path $rel 'nota.md')
    New-Item -ItemType Directory -Path (Join-Path $rel 'sub') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $rel 'sub/x.html') -Value '<!doctype html><title>x</title>' -Encoding UTF8
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'subpasta em relatorios') 'validador reprova subpasta em relatorios/'
    Remove-Item (Join-Path $rel 'sub') -Recurse
    Set-Content -LiteralPath (Join-Path $rel 'vazamento.html') -Value ('<p>chave: ' + 'AKIA' + 'ABCDEFGHIJKLMNOP' + '</p>') -Encoding UTF8   # montado em partes para não aparecer como literal
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'possível segredo em vazamento\.html') 'validador procura segredo nos .html de relatorios/'
    Remove-Item (Join-Path $rel 'vazamento.html')
    New-Item -ItemType Directory -Path (Join-Path $dir 'outra-pasta') -Force | Out-Null
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'pasta não permitida na raiz') 'validador reprova pasta desconhecida na raiz do caso'
    Remove-Item (Join-Path $dir 'outra-pasta') -Recurse
    Remove-Item $rel -Recurse

    # 4) higiene: allowlist, segredo e nome de pasta
    $ev = Join-Path $dir 'anexos/evidencias'
    [System.IO.File]::WriteAllBytes((Join-Path $ev 'print.png'), [byte[]](137, 80, 78, 71))
    Set-Content -LiteralPath (Join-Path $dir 'anexos/trabalho/dump.json') -Value '{"a":1}'
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene aprova png em evidencias e ignora anexos/trabalho'
    Set-Content -LiteralPath (Join-Path $ev 'dump.json') -Value '{"a":1}'
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'extensão') 'higiene reprova .json em evidencias'
    Remove-Item (Join-Path $ev 'dump.json')
    New-Item -ItemType Directory -Path (Join-Path $ev 'meu-worktree') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $ev 'meu-worktree/README.md') -Value 'x'
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'pasta rejeitada') 'higiene reprova pasta cujo nome contém worktree'
    Remove-Item (Join-Path $ev 'meu-worktree') -Recurse -Force
    $ctl = Join-Path $ev 'controle.md'
    [System.IO.File]::WriteAllText($ctl, ("texto com " + [char]0 + "4-analise quebrado`n"))
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'caractere de controle') 'higiene reprova caractere de controle (NUL) em .md'
    Remove-Item $ctl
    # SecretKey= com 40 caracteres base64 (formato de AWS secret access key); valor fictício montado em partes
    $arqSk = Join-Path $ev 'conn-teste.md'
    Set-Content -LiteralPath $arqSk -Value ('Service=sa-east-1;AccessKey=AKIA***;SecretKey=' + 'aB3dE5gH7jK9' + 'mN1pQ3sT5vW7' + 'yZ9bC1dE3fG5' + '/+Xq') -Encoding UTF8
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'secretkey-atribuida' -and $r.Saida -notmatch 'aB3dE5gH7jK9') 'higiene reprova SecretKey= de 40 caracteres sem exibir o valor'
    Set-Content -LiteralPath $arqSk -Value 'Service=sa-east-1;AccessKey=AKIA***;SecretKey=[REDACTED]' -Encoding UTF8
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene aprova SecretKey= mascarado'
    Remove-Item -LiteralPath $arqSk
    $segredo = 'AKIA' + 'ABCDEFGHIJKLMNOP'   # montado em partes para não aparecer como literal neste arquivo
    Add-Content -LiteralPath (Join-Path $dir '03-evidencias.md') -Value "chave: $segredo"
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'chave-aws-id') 'higiene detecta ID de chave AWS sem exibir o valor'
    Confirmar ($r.Saida -notmatch [regex]::Escape($segredo)) 'a saída não contém o valor do segredo'

    # 5) sanitizar: simulação não grava; aplicar mascara
    $r = Rodar 'sanitizar-evidencias.ps1' @('-Path', $dir)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'SIMULAÇÃO' -and (Get-Content -Raw (Join-Path $dir '03-evidencias.md')) -match $segredo) 'sanitizar em simulação não grava'
    $r = Rodar 'sanitizar-evidencias.ps1' @('-Path', $dir, '-Aplicar')
    Confirmar ((Get-Content -Raw (Join-Path $dir '03-evidencias.md')) -notmatch $segredo) 'sanitizar -Aplicar mascara o ID da chave'
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene volta a passar depois de sanitizar'

    # 5a) workflows: actions de terceiros fixadas por SHA
    $wfDir = Join-Path $repo '.github/workflows'
    New-Item -ItemType Directory -Path $wfDir -Force | Out-Null
    $wf = Join-Path $wfDir 'teste.yml'
    [System.IO.File]::WriteAllText($wf, "jobs:`n  a:`n    steps:`n      - uses: actions/checkout@v4`n")
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'action sem SHA fixado') 'higiene reprova action de workflow sem SHA fixado'
    [System.IO.File]::WriteAllText($wf, "jobs:`n  a:`n    steps:`n      - uses: actions/checkout@11d5960a326750d5838078e36cf38b85af677262 # v4.4.0`n      - uses: ./.github/acao-local`n")
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene aprova action fixada por SHA e ação local'
    Remove-Item -LiteralPath (Join-Path $repo '.github') -Recurse -Force

    # 5b) base-conhecimento: sem ID de conta de 12 dígitos e com frontmatter obrigatório
    $baseDir = Join-Path $repo 'base-conhecimento/11-IA/Casos-Reais/AWS'
    New-Item -ItemType Directory -Path $baseDir -Force | Out-Null
    $notaBase = Join-Path $baseDir 'nota-de-teste.md'
    $fmValido = "---`nknowledge_type: case_history`nstatus: historical`nowner: devops`nsource: internal`nhistorical: true`n---`n`n# Nota`n"
    [System.IO.File]::WriteAllText($notaBase, $fmValido)
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene aprova nota da base com frontmatter válido'
    [System.IO.File]::WriteAllText($notaBase, $fmValido + "Conta: 123456789012`n")
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'ID de conta') 'higiene reprova ID de conta de 12 dígitos na base'
    [System.IO.File]::WriteAllText($notaBase, "# Nota sem frontmatter`n")
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'sem frontmatter') 'higiene reprova nota da base sem frontmatter'
    [System.IO.File]::WriteAllText($notaBase, $fmValido.Replace('status: historical', 'status: qualquer'))
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'valor inválido em status') 'higiene reprova valor inválido no frontmatter da base'
    Remove-Item -LiteralPath (Join-Path $repo 'base-conhecimento') -Recurse -Force

    # 5c) .ps1 com acento exige BOM UTF-8 (Windows PowerShell 5.1 lê UTF-8 sem BOM como ANSI)
    $dirPs1 = Join-Path $repo 'scripts'
    New-Item -ItemType Directory -Path $dirPs1 -Force | Out-Null
    $ps1Teste = Join-Path $dirPs1 'teste-bom.ps1'
    $conteudoPs1 = "Write-Output 'n$([char]0xE3)o'`n"
    [System.IO.File]::WriteAllText($ps1Teste, $conteudoPs1, [System.Text.UTF8Encoding]::new($false))
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match 'sem BOM UTF-8') 'higiene reprova .ps1 com acento e sem BOM'
    [System.IO.File]::WriteAllText($ps1Teste, $conteudoPs1, [System.Text.UTF8Encoding]::new($true))
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene aprova .ps1 com acento e com BOM'
    [System.IO.File]::WriteAllText($ps1Teste, "Write-Output 'ok'`n", [System.Text.UTF8Encoding]::new($false))
    $r = Rodar 'validate-repository-hygiene.ps1' @('-RootPath', $repo)
    Confirmar ($r.Codigo -eq 0) 'higiene aprova .ps1 só ASCII sem BOM'
    Remove-Item -LiteralPath $dirPs1 -Recurse -Force

    # 6) encerramento: exige situacao encerrado; simulação não move; confirmar move com manifesto
    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', $quar)
    Confirmar ($r.Codigo -ne 0 -and $r.Saida -match 'situacao: encerrado') 'encerrar recusa caso que não está encerrado'
    Set-CampoFrontmatter (Join-Path $dir '01-problema.md') 'situacao' 'encerrado'
    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', $quar)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'SIMULAÇÃO' -and (Test-Path (Join-Path $dir 'anexos/trabalho/dump.json'))) 'encerrar em simulação não move nada'
    # 6a) promoção à base-conhecimento: só avisa; a decisão continua humana
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $dir)
    Confirmar ($r.Saida -match 'WARNING:.*sem decis.o sobre a base-conhecimento') 'validador avisa encerrado sem decisão sobre a base-conhecimento'
    Confirmar ($r.Saida -notmatch 'ERROR:.*base-conhecimento') 'a falta de decisão sobre a base não é erro'
    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', $quar)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'AVISO:.*n.o tem decis.o sobre a base-conhecimento') 'encerrar avisa quando o 07 não tem decisão sobre a base'
    $p07 = Join-Path $dir '07-retrospectiva.md'
    $t07 = [System.IO.File]::ReadAllText($p07)
    [System.IO.File]::WriteAllText($p07, [regex]::Replace($t07, '(?m)^- \[ \] Sim', '- [x] Sim'))
    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', $quar)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'AVISO:.*Promovido') 'encerrar avisa quando o 07 marca Sim e o 08 não registra a promoção'
    $p08 = Join-Path $dir '08-retomada.md'
    $t08 = [System.IO.File]::ReadAllText($p08)
    [System.IO.File]::WriteAllText($p08, $t08 + "`n- Promovido à base: ``base-conhecimento/09-Troubleshooting/teste.md```n")
    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', $quar)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -notmatch 'AVISO:') 'encerrar não avisa quando a promoção está registrada'
    [System.IO.File]::WriteAllText($p07, $t07)
    [System.IO.File]::WriteAllText($p08, $t08)

    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', (Join-Path (Split-Path -Parent $scripts) 'quarentena-teste'))
    Confirmar ($r.Codigo -ne 0) 'encerrar recusa quarentena dentro do repositório'
    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', $quar, '-Confirmar')
    Confirmar ($r.Codigo -eq 0 -and -not (Test-Path (Join-Path $dir 'anexos/trabalho/dump.json')) -and (Test-Path (Join-Path $quar "$id/anexos/trabalho/dump.json")) -and (Test-Path (Join-Path $quar "$id/manifesto.csv"))) 'encerrar -Confirmar move para a quarentena com manifesto'
    Confirmar (Test-Path (Join-Path $ev 'print.png')) 'o print permitido permanece no caso'

    # 7) quarentena: lista sem apagar
    $r = Rodar 'limpar-quarentena.ps1' @('-Quarentena', $quar)
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'Somente listagem' -and (Test-Path (Join-Path $quar $id))) 'limpar-quarentena só lista sem -Confirmar'

    # 7b) modelo 1 (importado): 01-07 obrigatórios, 04-analise-ia.md aceito, 08-11 opcionais
    $legado = Join-Path $aci '2026-06-01_loja-web_erro-413'
    New-Item -ItemType Directory -Path (Join-Path $legado 'anexos/evidencias') -Force | Out-Null
    $nomes = '01-problema.md', '02-contexto.md', '03-evidencias.md', '04-analise-ia.md', '05-correcao-sugerida.md', '06-validacao.md', '07-retrospectiva.md'
    foreach ($n in $nomes) { Set-Content -LiteralPath (Join-Path $legado $n) -Value "# $n" -Encoding UTF8 }
    $fmLegado = "---`nmodelo: 1`nid: 2026-06-01_loja-web_erro-413`ntopico: loja-web`njira: nao-aplicavel`nsituacao: encerrado`nia: [codex]`ncusto: nao-avaliado`nretencao: normal`n---`n`n# Problema`n"
    [System.IO.File]::WriteAllText((Join-Path $legado '01-problema.md'), $fmLegado)
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $legado)
    Confirmar ($r.Codigo -eq 0) 'modelo 1 com 01-07 (e 04-analise-ia.md) passa sem 08-11'
    Remove-Item (Join-Path $legado '07-retrospectiva.md')
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $legado)
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match '07-retrospectiva') 'modelo 1 sem o 07 falha'

    # 7c) reabertura: promoção do modelo 1 ao 2 e reabertura de caso do modelo 2
    Set-Content -LiteralPath (Join-Path $legado '07-retrospectiva.md') -Value '# 07-retrospectiva.md' -Encoding UTF8
    $idLegado = Split-Path -Leaf $legado
    $r = Rodar 'reabrir-acionamento.ps1' @('-Caso', $idLegado, '-Motivo', 'Documentar no Jira', '-RootPath', $aci, '-Jira', 'FIN-120', '-WhatIf')
    Confirmar ($r.Codigo -eq 0 -and $r.Saida -match 'modelo: 1 -> 2' -and (Get-Frontmatter (Join-Path $legado '01-problema.md')).Campos['modelo'] -eq '1') 'reabrir -WhatIf mostra o plano e não altera nada'
    $r = Rodar 'reabrir-acionamento.ps1' @('-Caso', $idLegado, '-Motivo', 'Documentar no Jira', '-RootPath', $aci)
    Confirmar ($r.Codigo -ne 0) 'reabrir recusa caso importado sem chave Jira'
    $r = Rodar 'reabrir-acionamento.ps1' @('-Caso', $idLegado, '-Motivo', 'Documentar no Jira', '-RootPath', $aci, '-Jira', 'FIN-120', '-Ia', 'claude')
    $c1 = (Get-Frontmatter (Join-Path $legado '01-problema.md')).Campos
    Confirmar ($r.Codigo -eq 0 -and $c1['modelo'] -eq '2' -and $c1['situacao'] -eq 'aberto' -and $c1['jira'] -eq 'FIN-120') 'reabrir promove o modelo 1 ao 2 e abre o caso'
    Confirmar ((Test-Path (Join-Path $legado '04-analise.md')) -and -not (Test-Path (Join-Path $legado '04-analise-ia.md')) -and (Test-Path (Join-Path $legado '11-relatorio-gerencial.html'))) 'reabrir renomeia o 04 e cria 08-11'
    Confirmar (($c1['ia'] -contains 'codex') -and ($c1['ia'] -contains 'claude') -and (Read-TextoUtf8 (Join-Path $legado '08-retomada.md')) -match '## Reabertura') 'reabrir preserva e acrescenta a IA e registra no 08'
    $r = Rodar 'validate-acionamentos.ps1' @('-CasePath', $legado)
    Confirmar ($r.Codigo -eq 0) 'validador aprova o caso reaberto (modelo 2)'
    $r = Rodar 'reabrir-acionamento.ps1' @('-Caso', $idLegado, '-Motivo', 'de novo', '-RootPath', $aci)
    Confirmar ($r.Codigo -ne 0) 'reabrir recusa caso já aberto no modelo 2'

    Set-CampoFrontmatter (Join-Path $dir '01-problema.md') 'situacao' 'encerrado'
    Set-CampoFrontmatter (Join-Path $dir '01-problema.md') 'data_encerramento' '2026-11-02'
    $p08c = Join-Path $dir '08-retomada.md'
    Write-TextoUtf8 $p08c ((Read-TextoUtf8 $p08c).Replace('ENCERRAMENTO_APROVADO: NAO', 'ENCERRAMENTO_APROVADO: SIM'))
    $r = Rodar 'reabrir-acionamento.ps1' @('-Caso', $id, '-Motivo', 'Retomar o caso', '-RootPath', $aci)
    $c2 = (Get-Frontmatter (Join-Path $dir '01-problema.md')).Campos
    Confirmar ($r.Codigo -eq 0 -and $c2['situacao'] -eq 'aberto' -and -not $c2['data_encerramento'] -and (Read-TextoUtf8 $p08c) -match 'ENCERRAMENTO_APROVADO: NAO') 'reabrir caso encerrado do modelo 2 limpa o encerramento'

    # 7d) reencerramento antes de a quarentena anterior vencer: uma pasta por encerramento
    Set-CampoFrontmatter (Join-Path $dir '01-problema.md') 'situacao' 'encerrado'
    Set-Content -LiteralPath (Join-Path $dir 'anexos/trabalho/dump2.json') -Value '{"b":2}'
    $r = Rodar 'encerrar-acionamento.ps1' @('-Caso', $id, '-RootPath', $aci, '-Quarentena', $quar, '-Confirmar')
    Confirmar ($r.Codigo -eq 0 -and (Test-Path (Join-Path $quar "${id}__2/anexos/trabalho/dump2.json"))) 'reencerrar caso reaberto cria nova pasta de quarentena'

    # 8) índice e relatórios
    $r = Rodar 'sincronizar-acionamentos.ps1' @('-RootPath', $aci, '-Aplicar')
    Confirmar (Test-Path (Join-Path $aci 'INDEX.md')) 'sincronizar gera o INDEX.md'
    $r = Rodar 'gerar-relatorios.ps1' @('-RootPath', $aci, '-Saida', (Join-Path $base 'relatorios'), '-Mes', '2026-11', '-RepoUrl', 'https://exemplo.test/org/repo')
    Confirmar ($r.Codigo -eq 0 -and (Test-Path (Join-Path $base 'relatorios/relatorio-consolidado.html'))) 'gerar-relatorios cria o consolidado'
    $mdRel = Join-Path $base 'relatorios/relatorio-2026-11.md'
    $textoMd = if (Test-Path $mdRel) { [System.IO.File]::ReadAllText($mdRel) } else { '' }
    Confirmar ($textoMd -match 'OPS-101' -and $textoMd -match 'Teste' -and $textoMd -match 'https://exemplo\.test/org/repo/tree/main/acionamentos/') 'relatório mensal em Markdown traz Jira, solicitante e link do acionamento'
    Confirmar ($textoMd.Length -gt 0 -and $textoMd -notmatch '[\x00-\x08\x0B\x0C\x0E-\x1F]') 'relatório mensal em Markdown não tem caractere de controle'
    Confirmar ($textoMd -match '\| Acionamento \| Situação \|' -and $textoMd -match '## Abertos no mês \(' -and $textoMd -notmatch 'ainda em andamento\)') 'relatório mensal mostra a situação de cada acionamento e não rotula abertos como em andamento'

    # 8b) promoção à base-conhecimento pendente no relatório mensal (só modelo 2 encerrado)
    $gerarMd = {
        $null = Rodar 'gerar-relatorios.ps1' @('-RootPath', $aci, '-Saida', (Join-Path $base 'relatorios'), '-Mes', '2026-11', '-RepoUrl', 'https://exemplo.test/org/repo')
        $md = [System.IO.File]::ReadAllText($mdRel)
        if ($md -match '(?s)## Promoção à base-conhecimento pendente.*') { return @{ Texto = $md; Secao = $Matches[0] } }
        return @{ Texto = $md; Secao = '' }
    }
    $rel = & $gerarMd
    Confirmar ($rel.Secao -match [regex]::Escape($id) -and $rel.Secao -match 'sem decisão no 07' -and $rel.Texto -match 'promoção à base-conhecimento pendente:\*\* \d+') 'relatório mensal lista encerrado modelo 2 sem decisão de promoção'
    $p07r = Join-Path $dir '07-retrospectiva.md'
    $p08r = Join-Path $dir '08-retomada.md'
    $o07 = Read-TextoUtf8 $p07r
    $o08 = Read-TextoUtf8 $p08r
    Write-TextoUtf8 $p07r ([regex]::Replace($o07, '(?m)^- \[ \] Sim', '- [x] Sim'))
    $rel = & $gerarMd
    Confirmar ($rel.Secao -match [regex]::Escape($id) -and $rel.Secao -match 'marcado Sim, sem registro no 08') 'relatório mensal lista Sim sem registro de promoção no 08'
    Write-TextoUtf8 $p08r ($o08 + "`n- Promovido à base: ``base-conhecimento/09-Troubleshooting/teste.md```n")
    $rel = & $gerarMd
    Confirmar ($rel.Secao -notmatch [regex]::Escape($id) -and $rel.Secao -match 'Nenhum\.' -and $rel.Texto -notmatch 'promoção à base-conhecimento pendente:\*\*') 'relatório mensal não lista caso com promoção registrada'
    Write-TextoUtf8 $p07r $o07
    Write-TextoUtf8 $p08r $o08

    # 9) último dia útil do mês (só fim de semana conta; feriados não são tratados)
    $casosDiaUtil = @{ '2026-10-30' = 'true'; '2026-10-29' = 'false'; '2026-10-31' = 'false'; '2026-11-30' = 'true'; '2026-11-27' = 'false'; '2026-02-27' = 'true' }
    $divergentes = @($casosDiaUtil.Keys | Where-Object { ((Rodar 'ultimo-dia-util.ps1' @('-Data', $_)).Saida.Trim()) -ne $casosDiaUtil[$_] })
    Confirmar ($divergentes.Count -eq 0) ('ultimo-dia-util acerta as 6 datas de teste' + $(if ($divergentes.Count) { ' (divergem: ' + ($divergentes -join ', ') + ')' }))

    # 10) fechamento semanal: detecção de trabalho em andamento e checklist (somente leitura)
    $fs = Join-Path $base 'fechamento'
    New-Item -ItemType Directory -Path (Join-Path $fs 'acionamentos') -Force | Out-Null
    Copy-Item -Path $scripts -Destination (Join-Path $fs 'scripts') -Recurse
    $gitFs = @('-C', $fs, '-c', 'user.name=smoke', '-c', 'user.email=smoke@exemplo.test', '-c', 'core.hooksPath=')
    $null = & git -C $fs init -q -b main 2>&1
    $null = & git @gitFs add -A 2>&1; $null = & git @gitFs commit -q -m base 2>&1
    $null = & git @gitFs switch -q -c docs/atualizacao-semanal-2026-w48 2>&1
    $argsFs = @('-Worktree', $fs, '-Semana', '2026-w48')
    $r = Rodar 'fechamento-semanal.ps1' ($argsFs + '-Detectar')
    Confirmar ($r.Codigo -eq 0 -and ($r.Saida | ConvertFrom-Json).emAndamento -eq $false) 'fechamento -Detectar retorna livre sem alterações locais'
    $r = Rodar 'fechamento-semanal.ps1' ($argsFs + @('-Detectar', '-SemOrca'))
    Confirmar ($r.Codigo -eq 0) 'fechamento ainda aceita -SemOrca'
    $null = Rodar 'criar-acionamento.ps1' @('-Topico', 'fechamento', '-Jira', 'OPS-9001', '-Ia', 'codex,claude', '-Custo', 'nao', '-AcionadoPor', 'Teste', '-Responsavel', 'Teste', '-RootPath', (Join-Path $fs 'acionamentos'), '-Data', '2026-11-27')
    $r = Rodar 'fechamento-semanal.ps1' ($argsFs + '-Detectar')
    $det = $r.Saida | ConvertFrom-Json
    Confirmar ($r.Codigo -eq 3 -and $det.emAndamento -and $det.naoCommitados -gt 0) 'fechamento -Detectar sinaliza arquivos não commitados (código 3)'
    $casoFs = Join-Path $fs 'acionamentos/2026-11-27_fechamento_ops-9001'
    Set-Content -LiteralPath (Join-Path $casoFs '05-extra.md') -Value '# extra' -Encoding UTF8
    Set-CampoFrontmatter (Join-Path $casoFs '01-problema.md') 'ia' '[codex, claude, gemini]'   # gemini sem linha no 08
    $null = & git @gitFs add -A 2>&1; $null = & git @gitFs commit -q -m caso 2>&1
    $r = Rodar 'fechamento-semanal.ps1' $argsFs
    Confirmar ($r.Codigo -eq 1 -and $r.Saida -match '2026-11-27_fechamento_ops-9001.*OPS-9001') 'fechamento lista o caso alterado na semana'
    Confirmar ($r.Saida -match '05-extra\.md.*reservado') 'fechamento aponta arquivo fora da numeração 01 a 11'
    Confirmar ($r.Saida -match 'ia `gemini` sem linha no Registro de IA' -and $r.Saida -notmatch 'ia `claude` sem linha') 'fechamento aponta ia: sem registro no 08'
    Confirmar ($r.Saida -match 'validate-acionamentos: FALHOU' -and $r.Saida -match 'INDEX\.md mudaria') 'fechamento reporta validador e INDEX.md pendentes'
    Confirmar (-not (Test-Path (Join-Path $fs 'acionamentos/INDEX.md')) -and -not (& git -C $fs status --porcelain)) 'fechamento não grava nada no worktree'
    Confirmar ($r.Saida -match '## 7\. Relat.*09' -and $r.Saida -match '2026-11-27_fechamento_ops-9001`: 09 em branco') 'fechamento lista o caso com o 09 em branco'
    Preencher09 (Join-Path $casoFs '09-relatorio-inicio-fim.html')
    $null = & git @gitFs add -A 2>&1; $null = & git @gitFs commit -q -m 'nove preenchido' 2>&1
    $r = Rodar 'fechamento-semanal.ps1' $argsFs
    Confirmar ($r.Saida -match 'Todos os casos alterados t.* o 09 preenchido' -and $r.Saida -notmatch '09 em branco') 'fechamento não aponta o 09 depois de preenchido'
    $r = Rodar 'fechamento-semanal.ps1' @('-Worktree', (Join-Path $base 'nao-existe'), '-Detectar')
    Confirmar ($r.Codigo -eq 2) 'fechamento retorna erro (código 2) sem worktree'
}
finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output ("RESUMO: passos={0} falhas={1}" -f $passos, $falhas.Count)
if ($falhas.Count) { exit 1 }
exit 0
