<#
.SYNOPSIS
    Crea o sostituisce il modello su Analysis Services, dà al servizio la lettura delle viste ed elabora tutto.
.EXAMPLE
    ./scripts/02_pubblica.ps1
    ./scripts/02_pubblica.ps1 -ModelName WWI_Vendite_Test -DwhDatabase WWI_DWH_Test
#>
[CmdletBinding()]
param(
    [string]$Server = 'localhost',       # Analysis Services in modalità Tabular
    [string]$SqlServer = 'localhost',    # SQL Server del data warehouse
    [ValidatePattern('^[A-Za-z0-9_]+$')][string]$DwhDatabase = 'WWI_DWH',
    [ValidatePattern('^[A-Za-z0-9_]+$')][string]$ModelName = 'WWI_Vendite',
    [string]$SsasAccount = 'NT Service\MSSQLServerOLAPService',
    [switch]$SkipPermissions
)
. "$PSScriptRoot\common.ps1"

if (-not $SkipPermissions) {
    $env:DwhDb = $DwhDatabase
    $env:SsasAccount = $SsasAccount
    & sqlcmd -S $SqlServer -E -C -b -I -f 65001 -i "$PSScriptRoot\01_permessi.sql"
    if ($LASTEXITCODE -ne 0) { throw 'Permessi non assegnati.' }
}

$json = Get-Content "$PSScriptRoot\..\model\model.bim" -Raw -Encoding UTF8
# La lettura con TOM segnala subito un modello scritto male.
$null = [Microsoft.AnalysisServices.Tabular.JsonSerializer]::DeserializeDatabase($json)

$database = $json | ConvertFrom-Json
$database.name = $ModelName
$source = $database.model.dataSources[0]
$source.connectionDetails.address.server = $SqlServer
$source.connectionDetails.address.database = $DwhDatabase
$source.credential.path = "$SqlServer;$DwhDatabase"

Invoke-Tmsl $Server @{ createOrReplace = @{ object = @{ database = $ModelName }; database = $database } }
Invoke-Tmsl $Server @{ refresh = @{ type = 'full'; objects = @(@{ database = $ModelName }) } }
Write-Host "Modello $ModelName pubblicato ed elaborato."
