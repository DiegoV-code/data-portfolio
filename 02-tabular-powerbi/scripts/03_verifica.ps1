# Confronta le misure del modello con le stesse somme calcolate in SQL.
param([string]$Server = 'localhost')
$ErrorActionPreference = 'Stop'
$lib = 'C:\Program Files\Microsoft SQL Server Management Studio 22\Release\Common7\IDE'
[void][Reflection.Assembly]::LoadFrom("$lib\Microsoft.AnalysisServices.AdomdClient.dll")

function Get-Dax([string]$query, [string]$extra = '') {
    $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection("Data Source=$Server;Catalog=WWI_Vendite;$extra")
    $c.Open()
    try { $cmd = $c.CreateCommand(); $cmd.CommandText = $query; $r = $cmd.ExecuteReader(); [void]$r.Read(); [decimal]$r.GetValue(0) }
    finally { $c.Close() }
}
function Get-Sql([string]$query) {
    $c = New-Object System.Data.SqlClient.SqlConnection("Server=$Server;Database=WWI_DWH;Integrated Security=true")
    $c.Open()
    try { $cmd = $c.CreateCommand(); $cmd.CommandText = $query; [decimal]$cmd.ExecuteScalar() }
    finally { $c.Close() }
}
$script:failed = 0
function Test-Value($name, $dax, $sql) {
    $ok = [math]::Abs($dax - $sql) -lt 0.0001
    if (-not $ok) { $script:failed++ }
    '{0,-4} {1,-36} DAX={2} SQL={3}' -f $(if ($ok) { 'OK' } else { 'KO' }), $name, [math]::Round($dax, 4), [math]::Round($sql, 4)
}
function Test-Measure($name, $measure, $sql, $filter = '') {
    $expr = if ($filter) { "CALCULATE([$measure], $filter)" } else { "[$measure]" }
    Test-Value $name (Get-Dax "EVALUATE ROW(`"v`", $expr)") (Get-Sql $sql)
}

$s = 'FROM rpt.Sales s JOIN rpt.Date d ON d.DateKey = s.DateKey JOIN rpt.Customer c ON c.CustomerKey = s.CustomerKey'
Test-Measure 'Fatturato netto' 'Fatturato netto' "SELECT SUM(s.NetAmount) $s"
Test-Measure 'Margine' 'Margine' "SELECT SUM(s.Profit) $s"
Test-Measure 'Margine %' 'Margine %' "SELECT CAST(SUM(s.Profit) AS float)/SUM(s.NetAmount) $s"
Test-Measure 'Numero fatture' 'Numero fatture' "SELECT COUNT(DISTINCT s.InvoiceID) $s"
Test-Measure 'Clienti attivi' 'Clienti attivi' "SELECT COUNT(DISTINCT c.CustomerID) $s"
Test-Measure 'Fatturato 2015' 'Fatturato netto' "SELECT SUM(s.NetAmount) $s WHERE d.Year = 2015" 'Data[Anno] = 2015'
Test-Measure 'Anno precedente nel 2016' 'Fatturato anno precedente' "SELECT SUM(s.NetAmount) $s WHERE d.Date BETWEEN '20150101' AND '20150531'" 'Data[Anno] = 2016'
Test-Measure 'Anno precedente nel 2015' 'Fatturato anno precedente' "SELECT SUM(s.NetAmount) $s WHERE d.Year = 2014" 'Data[Anno] = 2015'
Test-Value 'Anno precedente vuoto su piu anni' (Get-Dax 'EVALUATE ROW("v", IF(ISBLANK([Fatturato anno precedente]), 1, 0))') 1
Test-Measure 'Da inizio anno, maggio 2016' 'Fatturato da inizio anno' "SELECT SUM(s.NetAmount) $s WHERE d.Year = 2016" 'Data[AnnoMese] = "2016-05"'
Test-Measure 'Territorio Southwest' 'Fatturato netto' "SELECT SUM(s.NetAmount) $s WHERE c.SalesTerritory = 'Southwest'" 'Cliente[Territorio] = "Southwest"'
Test-Measure 'Quantita ordinata' 'Quantità ordinata' 'SELECT SUM(CAST(Quantity AS bigint)) FROM rpt.Orders'
Test-Measure 'Percentuale prelevata' '% prelevata' 'SELECT CAST(SUM(PickedQuantity) AS float)/SUM(Quantity) FROM rpt.Orders'
Test-Measure 'Giorni alla consegna' 'Giorni medi alla consegna prevista' "SELECT AVG(CAST(DATEDIFF(day, CONVERT(date, CAST(OrderDateKey AS char(8))), CONVERT(date, CAST(ExpectedDeliveryDateKey AS char(8)))) AS float)) FROM rpt.Orders"
Test-Measure 'Consegne previste nel 2016' 'Quantità in consegna prevista' 'SELECT SUM(Quantity) FROM rpt.Orders WHERE ExpectedDeliveryDateKey BETWEEN 20160101 AND 20161231' 'Data[Anno] = 2016'
Test-Value 'Ruolo Southwest (sicurezza di riga)' (Get-Dax 'EVALUATE ROW("v", [Fatturato netto])' 'Roles=Territorio Southwest') (Get-Sql "SELECT SUM(s.NetAmount) $s WHERE c.SalesTerritory = 'Southwest'")

if ($script:failed) { throw "$script:failed controlli falliti" }
'Tutti i controlli superati'
