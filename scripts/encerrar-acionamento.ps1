<#
.SYNOPSIS
Limpa os anexos fora da allowlist de um acionamento encerrado, enviando-os à quarentena. Simulação por padrão.

.DESCRIPTION
Pré-requisito humano: situacao: encerrado no frontmatter do 01-problema.md. O script lista tudo que não está
na allowlist (inclusive anexos/trabalho/). Com -Confirmar, MOVE esses arquivos para
<quarentena>\<acionamento>\, grava manifesto (caminho, tamanho, SHA-256, motivo) e registra a contagem no
08-retomada.md. Nada é apagado: a exclusão definitiva é feita depois, por limpar-quarentena.ps1.
Casos com retencao: estendida não passam por aqui sem decisão humana.

.EXAMPLE
.\scripts\encerrar-acionamento.ps1 -Caso 2026-10-30_ops-100_ops-101
.\scripts\encerrar-acionamento.ps1 -Caso 2026-10-30_ops-100_ops-101 -Confirmar
#>
#Requires -Version 7.0
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory = $true)][string]$Caso,
    [string]$RootPath,
    [string]$Quarentena,
    [int]$Dias = 30,
    [switch]$Confirmar
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

if ([string]::IsNullOrWhiteSpace($RootPath)) { $RootPath = Join-Path $script:RepoRoot 'acionamentos' }
if ([string]::IsNullOrWhiteSpace($Quarentena)) { $Quarentena = Get-CaminhoQuarentena }
$dir = if (Test-Path -LiteralPath $Caso -PathType Container) { (Resolve-Path -LiteralPath $Caso).Path } else { Join-Path $RootPath $Caso }
if (-not (Test-Path -LiteralPath $dir -PathType Container)) { throw "Acionamento não encontrado: $Caso" }
$id = Split-Path -Leaf $dir

$fm = Get-Frontmatter (Join-Path $dir '01-problema.md')
if (-not $fm.Existe) { throw '01-problema.md sem frontmatter.' }
if (([string]$fm.Campos['situacao']) -ne 'encerrado') { throw "O acionamento precisa estar com situacao: encerrado (decisão humana) antes da limpeza. Situação atual: '$($fm.Campos['situacao'])'." }
if ($fm.Campos.Contains('retencao') -and $fm.Campos['retencao'] -eq 'estendida') { throw 'retencao: estendida. A limpeza exige decisão humana explícita; remova a retenção ou trate à mão.' }
if (Test-CaminhoDentroDoRepo $Quarentena) { throw "A quarentena não pode ficar dentro do repositório: $Quarentena" }

# A limpeza move os anexos para a quarentena; o rascunho de uma nota da base precisa das evidências.
$promocao = Get-DecisaoPromocao $dir
if ($promocao.Decisao -eq 'indefinida') {
    Write-Output 'AVISO: o 07-retrospectiva.md não tem decisão sobre a base-conhecimento (Sim ou Não). Decida antes de mover os anexos.'
}
elseif ($promocao.Decisao -eq 'sim' -and -not $promocao.Promovido) {
    Write-Output "AVISO: o 07 marca promoção à base-conhecimento e o 08 ainda não registra 'Promovido à base:'. Redija a nota antes de mover os anexos."
}

$fora = [System.Collections.Generic.List[object]]::new()
foreach ($f in Get-ChildItem -LiteralPath $dir -File -Recurse -Force) {
    $rel = $f.FullName.Substring($dir.Length).TrimStart('\', '/').Replace('\', '/')
    $classe = Get-ClasseDeArquivo $rel
    if ($classe.Classe -eq 'fora-da-allowlist') { $fora.Add([pscustomobject]@{ Relativo = $rel; Bytes = $f.Length; Motivo = $classe.Motivo; Caminho = $f.FullName }) }
}
$bytes = ($fora | Measure-Object Bytes -Sum).Sum
if (-not $bytes) { $bytes = 0 }
Write-Output ("Acionamento: {0}" -f $id)
Write-Output ("Fora da allowlist: {0} arquivos, {1:N1} MB" -f $fora.Count, ($bytes / 1MB))
$fora | Group-Object Motivo | Sort-Object Count -Descending | Select-Object -First 8 | ForEach-Object { Write-Output ("  {0,6}  {1}" -f $_.Count, $_.Name) }
$fora | Group-Object { [System.IO.Path]::GetExtension($_.Relativo).ToLowerInvariant() } | Sort-Object Count -Descending | Select-Object -First 6 | ForEach-Object { Write-Output ("  ext {0,-8} {1}" -f $_.Name, $_.Count) }

if ($fora.Count -eq 0) { Write-Output 'Nada a limpar.'; exit 0 }
if (-not $Confirmar) {
    Write-Output "SIMULAÇÃO: nada foi movido. Destino previsto: $(Join-Path $Quarentena $id) (prazo $Dias dias). Use -Confirmar para mover."
    exit 0
}

if ($PSCmdlet.ShouldProcess($id, "Mover $($fora.Count) arquivos para a quarentena")) {
    $destino = Join-Path $Quarentena $id
    # Caso reaberto e encerrado de novo antes de a quarentena anterior vencer: uma pasta por encerramento.
    for ($n = 2; Test-Path -LiteralPath $destino; $n++) { $destino = Join-Path $Quarentena "${id}__$n" }
    New-Item -ItemType Directory -Path $destino -Force | Out-Null
    $manifesto = [System.Collections.Generic.List[string]]::new()
    $manifesto.Add('caminho;bytes;sha256;motivo')
    foreach ($item in $fora) {
        $alvo = Join-Path $destino ($item.Relativo.Replace('/', [System.IO.Path]::DirectorySeparatorChar))
        New-Item -ItemType Directory -Path (Split-Path -Parent $alvo) -Force | Out-Null
        $hash = (Get-FileHash -LiteralPath $item.Caminho -Algorithm SHA256).Hash
        Move-Item -LiteralPath $item.Caminho -Destination $alvo
        $manifesto.Add(('{0};{1};{2};{3}' -f $item.Relativo, $item.Bytes, $hash, $item.Motivo))
    }
    Write-TextoUtf8 (Join-Path $destino 'manifesto.csv') (($manifesto -join "`n") + "`n")
    $meta = @{ id = $id; data = (Get-Date -Format 'yyyy-MM-dd'); dias = $Dias; arquivos = $fora.Count; bytes = [long]$bytes } | ConvertTo-Json
    Write-TextoUtf8 (Join-Path $destino '.quarentena.json') $meta
    # remove pastas vazias fora das permitidas
    Get-ChildItem -LiteralPath $dir -Directory -Recurse -Force | Sort-Object { $_.FullName.Length } -Descending | ForEach-Object {
        $rel = $_.FullName.Substring($dir.Length).TrimStart('\', '/').Replace('\', '/')
        $manter = $rel -in 'anexos', 'anexos/evidencias', 'anexos/aprovacao', 'anexos/trabalho'
        if (-not $manter -and -not (Get-ChildItem -LiteralPath $_.FullName -Force)) { Remove-Item -LiteralPath $_.FullName -Force }
    }
    $r08 = Join-Path $dir '08-retomada.md'
    if (Test-Path -LiteralPath $r08) {
        $t = Read-TextoUtf8 $r08
        $linha = ('- Anexos fora da allowlist enviados à quarentena: {0} arquivos, {1:N1} MB, em {2}' -f $fora.Count, ($bytes / 1MB), (Get-Date -Format 'yyyy-MM-dd'))
        $t = [regex]::Replace($t, '(?m)^- Anexos fora da allowlist enviados à quarentena:.*$', { param($m) $linha })
        Write-TextoUtf8 $r08 $t
    }
    Write-Output "Movidos $($fora.Count) arquivos para $destino. Manifesto: manifesto.csv. Exclusão definitiva só depois de $Dias dias, com scripts/limpar-quarentena.ps1."
}
