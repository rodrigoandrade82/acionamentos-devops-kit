<#
.SYNOPSIS
Informa se uma data é o último dia útil (segunda a sexta) do mês. Imprime true ou false.

.DESCRIPTION
Usado pelo workflow do relatório mensal. Considera só fim de semana: feriados NÃO são tratados. Sem -Data, usa a data de hoje
no horário de Brasília (UTC-3, sem horário de verão).

.EXAMPLE
.\scripts\ultimo-dia-util.ps1 -Data 2026-10-30   # true (31/10 é sábado)
.\scripts\ultimo-dia-util.ps1                    # hoje
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidatePattern('^\d{4}-\d{2}-\d{2}$')][string]$Data = (Get-Date).ToUniversalTime().AddHours(-3).ToString('yyyy-MM-dd')
)
$ErrorActionPreference = 'Stop'
$dia = [datetime]::ParseExact($Data, 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
$fimDeSemana = @([System.DayOfWeek]::Saturday, [System.DayOfWeek]::Sunday)

if ($fimDeSemana -contains $dia.DayOfWeek) { 'false'; return }
for ($proximo = $dia.AddDays(1); $proximo.Month -eq $dia.Month; $proximo = $proximo.AddDays(1)) {
    if ($fimDeSemana -notcontains $proximo.DayOfWeek) { 'false'; return }
}
'true'
