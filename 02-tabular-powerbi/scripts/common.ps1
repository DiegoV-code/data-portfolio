# Librerie di Analysis Services (arrivano con SSMS) e funzioni condivise dagli script.
$ErrorActionPreference = 'Stop'
$lib = 'C:\Program Files\Microsoft SQL Server Management Studio 22\Release\Common7\IDE'
foreach ($dll in 'Core', 'Tabular', 'AdomdClient') {
    [void][Reflection.Assembly]::LoadFrom("$lib\Microsoft.AnalysisServices.$dll.dll")
}

function Invoke-Tmsl {
    param([string]$Server, [hashtable]$Command)
    $as = New-Object Microsoft.AnalysisServices.Tabular.Server
    $as.Connect($Server)
    try {
        $result = $as.Execute(($Command | ConvertTo-Json -Depth 40))
        $errors = $result | ForEach-Object { $_.Messages } | Where-Object { $_.GetType().Name -eq 'XmlaError' }
        if ($errors) { throw ($errors.Description -join "`n") }
    }
    finally { $as.Disconnect() }
}
