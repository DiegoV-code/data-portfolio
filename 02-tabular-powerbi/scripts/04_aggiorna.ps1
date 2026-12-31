<#
.SYNOPSIS
    Rielabora il modello dopo il caricamento del data warehouse, senza ripubblicarlo.
.DESCRIPTION
    L'elaborazione è un'unica transazione: se fallisce resta interrogabile la versione precedente.
    Con un'edizione Enterprise (o Developer) si partizionerebbero i fatti per anno per elaborare solo l'ultimo;
    l'edizione Standard ammette una sola partizione per tabella.
#>
[CmdletBinding()]
param(
    [string]$Server = 'localhost',
    [string]$ModelName = 'WWI_Vendite'
)
. "$PSScriptRoot\common.ps1"

Invoke-Tmsl $Server @{ refresh = @{ type = 'full'; objects = @(@{ database = $ModelName }) } }

$as = New-Object Microsoft.AnalysisServices.Tabular.Server
$as.Connect($Server)
try {
    $as.Databases.GetByName($ModelName).Model.Tables |
        Where-Object { $_.Partitions[0].SourceType -eq 'M' } |
        ForEach-Object { [pscustomobject]@{ Tabella = $_.Name; Stato = $_.Partitions[0].State; Elaborata = $_.Partitions[0].RefreshedTime.ToLocalTime() } } |
        Format-Table -AutoSize
}
finally { $as.Disconnect() }
