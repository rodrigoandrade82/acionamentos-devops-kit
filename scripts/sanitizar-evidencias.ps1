<#
.SYNOPSIS
Sanitiza evidências em arquivos .md, .html e .txt. Simulação por padrão.

.DESCRIPTION
Mascara chaves de acesso AWS (mantém os 4 últimos caracteres), tokens, valores de bearer/basic, chaves
privadas, credenciais em URL e connection string, valores de senha/secret/token e e-mails. Mostra apenas
contagens por tipo; nunca imprime os valores. Sem -Aplicar, não grava nada. Não substitui revisão manual.

.EXAMPLE
.\scripts\sanitizar-evidencias.ps1 -Path .\acionamentos\2026-10-30_ops-100_ops-101
.\scripts\sanitizar-evidencias.ps1 -Path .\acionamentos\2026-10-30_ops-100_ops-101 -Aplicar
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Path,
    [switch]$Aplicar,
    [switch]$SemEmails
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

if (-not (Test-Path -LiteralPath $Path)) { Write-Error "Caminho não encontrado: $Path"; exit 1 }
$arquivos = @(Get-ChildItem -LiteralPath $Path -File -Recurse -Force | Where-Object {
        $_.Extension -in '.md', '.html', '.txt' -and $_.FullName -notmatch '[\\/]anexos[\\/]trabalho[\\/]'
    })

$contagem = [ordered]@{}
function Add-Contagem([string]$Tipo) { if ($contagem.Contains($Tipo)) { $contagem[$Tipo]++ } else { $contagem[$Tipo] = 1 } }

$totalArquivos = 0
foreach ($arq in $arquivos) {
    $original = Read-TextoUtf8 $arq.FullName
    $texto = $original

    # Chaves privadas inteiras
    $texto = [regex]::Replace($texto, '(?s)-----BEGIN [A-Z ]*PRIVATE KEY-----.*?-----END [A-Z ]*PRIVATE KEY-----', { param($m) Add-Contagem 'chave-privada'; '[REDACTED PRIVATE KEY]' })
    # Cabeçalho de chave privada solto (sem o bloco inteiro)
    $texto = [regex]::Replace($texto, '-----BEGIN [A-Z ]*PRIVATE KEY-----', { param($m) Add-Contagem 'chave-privada-cabecalho'; '[REDACTED PRIVATE KEY HEADER]' })
    # ID de chave AWS: mantém os 4 últimos
    $texto = [regex]::Replace($texto, '\b(AKIA|ASIA)[0-9A-Z]{16}\b', { param($m) Add-Contagem 'chave-aws-id'; $m.Value.Substring(0, 4) + '…' + $m.Value.Substring($m.Value.Length - 4) })

    foreach ($p in $script:PadroesSegredo) {
        if ($p.Nome -in 'chave-aws-id', 'chave-privada') { continue }
        $nome = $p.Nome; $grupo = $p.Grupo; $sempre = $p.Sempre
        $texto = [regex]::Replace($texto, $p.Regex, {
                param($m)
                $valor = $m.Groups[$grupo].Value
                if (-not $sempre -and (Test-ValorEhFalsoPositivo $valor)) { return $m.Value }
                Add-Contagem $nome
                if ($grupo -eq 0) { return '[REDACTED]' }
                $dentro = $m.Value
                return $dentro.Replace($valor, '[REDACTED]')
            })
    }

    # Caminho local de usuário: C:\Users\x, C:\\Users\\x (escapado) e /c/Users/x (Git Bash). Não afeta caminhos de API como /Users/ListUsers.
    $texto = [regex]::Replace($texto, '((?:C:|/c)(\\\\|[\\/])Users\2)(?!<usuario>|&lt;usuario)[^\\/\s`"''<>|&]+', { param($m) Add-Contagem 'caminho-local'; $m.Groups[1].Value + '<usuario>' }, 'IgnoreCase')
    if (-not $SemEmails) {
        $texto = [regex]::Replace($texto, '[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)+', { param($m) Add-Contagem 'email'; '<email>' })
    }

    if ($texto -ne $original) {
        $totalArquivos++
        if ($Aplicar) { Write-TextoUtf8 $arq.FullName $texto }
    }
}

$modo = if ($Aplicar) { 'APLICADO' } else { 'SIMULAÇÃO (nada foi gravado)' }
Write-Output "Modo: $modo | arquivos analisados: $($arquivos.Count) | arquivos com alteração: $totalArquivos"
if ($contagem.Count -eq 0) { Write-Output 'Nenhuma substituição necessária.' }
else { foreach ($k in $contagem.Keys) { Write-Output ('  {0,-22} {1}' -f $k, $contagem[$k]) } }
if (-not $Aplicar -and $contagem.Count) { Write-Output 'Use -Aplicar para gravar. Revise o diff antes de qualquer commit.' }
