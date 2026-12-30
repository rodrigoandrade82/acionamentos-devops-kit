<#
.SYNOPSIS
Lista e, com confirmação humana, exclui definitivamente as quarentenas vencidas.

.DESCRIPTION
Por padrão só lista. Com -Confirmar, pede para você digitar o id de cada acionamento antes de excluir.
A exclusão é irreversível. Nada é apagado automaticamente nem fora de uma sessão interativa.

.EXAMPLE
.\scripts\limpar-quarentena.ps1
.\scripts\limpar-quarentena.ps1 -Dias 30 -Confirmar
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$Quarentena,
    [int]$Dias = 30,
    [switch]$Confirmar
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/comum.ps1')

if ([string]::IsNullOrWhiteSpace($Quarentena)) { $Quarentena = Get-CaminhoQuarentena }
if (Test-CaminhoDentroDoRepo $Quarentena) { throw "A quarentena não pode ficar dentro do repositório: $Quarentena" }
if (-not (Test-Path -LiteralPath $Quarentena -PathType Container)) { Write-Output "Quarentena inexistente: $Quarentena"; exit 0 }

$hoje = Get-Date
$itens = foreach ($d in Get-ChildItem -LiteralPath $Quarentena -Directory) {
    $metaPath = Join-Path $d.FullName '.quarentena.json'
    if (-not (Test-Path -LiteralPath $metaPath)) { continue }
    $m = Get-Content -LiteralPath $metaPath -Raw | ConvertFrom-Json
    $data = [datetime]::ParseExact($m.data, 'yyyy-MM-dd', $null)
    $prazo = if ($m.dias) { [int]$m.dias } else { $Dias }
    [pscustomobject]@{ Id = $m.id; Data = $m.data; Idade = [int]($hoje - $data).TotalDays; Prazo = $prazo; Arquivos = $m.arquivos; MB = [math]::Round($m.bytes / 1MB, 1); Caminho = $d.FullName }
}
$itens = @($itens)
if ($itens.Count -eq 0) { Write-Output 'Nenhuma quarentena registrada.'; exit 0 }
$itens | ForEach-Object {
    $estado = if ($_.Idade -ge $_.Prazo) { 'VENCIDA' } else { "faltam $($_.Prazo - $_.Idade) dias" }
    Write-Output ('{0,-60} {1}  {2,4} dias  {3,7} arq  {4,9:N1} MB  {5}' -f $_.Id, $_.Data, $_.Idade, $_.Arquivos, $_.MB, $estado)
}
$vencidas = @($itens | Where-Object { $_.Idade -ge $_.Prazo })
Write-Output ("Total: {0} | vencidas: {1}" -f $itens.Count, $vencidas.Count)
if (-not $Confirmar) { Write-Output 'Somente listagem. Use -Confirmar para excluir as vencidas, uma a uma.'; exit 0 }
if (-not [Environment]::UserInteractive) { throw 'A exclusão exige sessão interativa.' }

foreach ($q in $vencidas) {
    $resposta = Read-Host "Digite o id '$($q.Id)' para EXCLUIR DEFINITIVAMENTE a pasta '$(Split-Path -Leaf $q.Caminho)' ($($q.Arquivos) arquivos, $($q.MB) MB), ou Enter para pular"
    if ($resposta -ceq $q.Id) {
        Remove-Item -LiteralPath $q.Caminho -Recurse -Force
        Write-Output "Excluída: $($q.Id)"
    }
    else { Write-Output "Mantida: $($q.Id)" }
}
