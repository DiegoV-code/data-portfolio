<#
.SYNOPSIS
    Prove di integrazione su database usa e getta: i database di lavoro non vengono toccati.
.DESCRIPTION
    Ripristina la sorgente come WideWorldImporters_Test, costruisce WWI_DWH_Test, esegue test_etl.sql
    e alla fine elimina entrambi.
#>
[CmdletBinding()]
param(
    [string]$Server = 'localhost',
    [string]$BackupFile = '',
    [string]$User = '',
    [switch]$KeepDatabases
)
$ErrorActionPreference = 'Stop'
$source = 'WideWorldImporters_Test'
$dwh = 'WWI_DWH_Test'
if (-not $BackupFile) { $BackupFile = Join-Path $PSScriptRoot '..\..\data\WideWorldImporters-Full.bak' }
if (Test-Path $BackupFile) { $BackupFile = (Resolve-Path $BackupFile).Path }   # altrimenti è un percorso sul server

$connection = @('-S', $Server, '-C', '-b', '-I')
if ($User) { $connection += @('-U', $User) } else { $connection += '-E' }
if ($env:OS -eq 'Windows_NT') { $connection += @('-f', '65001') }

function Remove-TestDatabase {
    foreach ($db in $dwh, $source) {
        & sqlcmd @connection -Q "IF DB_ID(N'$db') IS NOT NULL BEGIN ALTER DATABASE [$db] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$db]; END" | Out-Null
    }
}

Remove-TestDatabase
try {
    & (Join-Path $PSScriptRoot '..\deploy.ps1') -Server $Server -User $User -SourceDatabase $source -DwhDatabase $dwh -BackupFile $BackupFile
    # Seconda esecuzione sullo stesso database: gli script devono essere rieseguibili.
    & (Join-Path $PSScriptRoot '..\deploy.ps1') -Server $Server -User $User -SourceDatabase $source -DwhDatabase $dwh
    $env:SourceDb = $source
    $env:DwhDb = $dwh
    & sqlcmd @connection -i (Join-Path $PSScriptRoot 'test_etl.sql')
    if ($LASTEXITCODE -ne 0) { throw 'Prove fallite.' }
}
finally {
    if (-not $KeepDatabases) { Remove-TestDatabase }
}
