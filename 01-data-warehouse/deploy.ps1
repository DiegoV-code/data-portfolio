<#
.SYNOPSIS
    Crea o aggiorna il data warehouse, lo carica e controlla i risultati.
.EXAMPLE
    ./deploy.ps1                                  # aggiorna WWI_DWH e carica le novità
    ./deploy.ps1 -Rebuild                         # ricrea WWI_DWH da zero
    ./deploy.ps1 -BackupFile C:\bak\WideWorldImporters-Full.bak   # ripristina prima la sorgente, se manca
#>
[CmdletBinding()]
param(
    [string]$Server = 'localhost',
    [ValidatePattern('^[A-Za-z0-9_]+$')][string]$SourceDatabase = 'WideWorldImporters',
    [ValidatePattern('^[A-Za-z0-9_]+$')][string]$DwhDatabase = 'WWI_DWH',
    [string]$BackupFile = '',
    [string]$User = '',        # vuoto = autenticazione Windows; con utente, la password va in $env:SQLCMDPASSWORD
    [switch]$Rebuild,
    [switch]$SkipLoad,
    [switch]$CreateAgentJob
)
$ErrorActionPreference = 'Stop'
$env:SourceDb = $SourceDatabase    # sqlcmd legge le variabili anche dall'ambiente
$env:DwhDb = $DwhDatabase
$env:BackupFile = $BackupFile

$connection = @('-S', $Server, '-C', '-b', '-I')
if ($User) { $connection += @('-U', $User) } else { $connection += '-E' }
if ($env:OS -eq 'Windows_NT') { $connection += @('-f', '65001') }

function Invoke-Sql {
    param([string[]]$Arguments)
    & sqlcmd @connection @Arguments
    if ($LASTEXITCODE -ne 0) { throw "sqlcmd non riuscito: $($Arguments -join ' ')" }
}

if ($Rebuild) {
    Write-Host "Elimino $DwhDatabase"
    Invoke-Sql '-Q', "IF DB_ID(N'$DwhDatabase') IS NOT NULL BEGIN ALTER DATABASE [$DwhDatabase] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$DwhDatabase]; END"
}

$scripts = Get-ChildItem (Join-Path $PSScriptRoot 'sql') -Filter '*.sql' | Sort-Object Name
foreach ($script in $scripts) {
    if ($script.Name -like '00_*' -and -not $BackupFile) { continue }
    if ($script.Name -like '09_*' -and -not $CreateAgentJob) { continue }
    Write-Host "-- $($script.Name)"
    Invoke-Sql '-i', $script.FullName
}

if (-not $SkipLoad) {
    Write-Host 'Caricamento e controlli di qualità'
    Invoke-Sql '-d', $DwhDatabase, '-W', '-Q', 'SET NOCOUNT ON; EXEC etl.usp_Load_All; EXEC etl.usp_Check_Quality;'
}
