# Crea o sostituisce il modello su Analysis Services e lo elabora.
param([string]$Server = 'localhost')
$ErrorActionPreference = 'Stop'
$lib = 'C:\Program Files\Microsoft SQL Server Management Studio 22\Release\Common7\IDE'
foreach ($dll in 'Core', 'Tabular') { [void][Reflection.Assembly]::LoadFrom("$lib\Microsoft.AnalysisServices.$dll.dll") }

$json = Get-Content "$PSScriptRoot\..\model\model.bim" -Raw -Encoding UTF8
$db = [Microsoft.AnalysisServices.Tabular.JsonSerializer]::DeserializeDatabase($json)
$db.ID = $db.Name

$as = New-Object Microsoft.AnalysisServices.Tabular.Server
$as.Connect($Server)
try {
    $command = @{ createOrReplace = @{ object = @{ database = $db.Name }; database = ($json | ConvertFrom-Json) } }
    $refresh = @{ refresh = @{ type = 'full'; objects = @(@{ database = $db.Name }) } }
    foreach ($c in $command, $refresh) {
        $result = $as.Execute(($c | ConvertTo-Json -Depth 30))
        $errors = $result | ForEach-Object { $_.Messages } | Where-Object { $_.GetType().Name -eq 'XmlaError' }
        if ($errors) { throw ($errors.Description -join "`n") }
    }
    Write-Host "Modello $($db.Name) pubblicato ed elaborato."
}
finally { $as.Disconnect() }
