<#
.SYNOPSIS
    Confronta le misure DAX con le stesse grandezze calcolate in SQL sul data warehouse e prova la sicurezza.
.DESCRIPTION
    La prova della sicurezza dinamica assegna per poco il territorio Southwest all'utente corrente in
    dw.SecurityUserTerritory, poi rimette tutto com'era.
#>
[CmdletBinding()]
param(
    [string]$Server = 'localhost',
    [string]$SqlServer = 'localhost',
    [string]$DwhDatabase = 'WWI_DWH',
    [string]$ModelName = 'WWI_Vendite'
)
. "$PSScriptRoot\common.ps1"

function Get-Dax([string]$Expression, [string]$Filter = '', [string]$Extra = '') {
    if ($Filter) { $Expression = "CALCULATE($Expression, $Filter)" }
    $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection("Data Source=$Server;Catalog=$ModelName;$Extra")
    $c.Open()
    try {
        $command = $c.CreateCommand()
        $command.CommandText = "EVALUATE ROW(`"v`", $Expression)"
        $reader = $command.ExecuteReader()
        [void]$reader.Read()
        if ($reader.IsDBNull(0)) { return $null }
        return $reader.GetValue(0)
    }
    finally { $c.Close() }
}
function Get-Sql([string]$Query) {
    $c = New-Object System.Data.SqlClient.SqlConnection("Server=$SqlServer;Database=$DwhDatabase;Integrated Security=true")
    $c.Open()
    try {
        $command = $c.CreateCommand()
        $command.CommandText = $Query
        $value = $command.ExecuteScalar()
        if ($value -is [DBNull]) { return $null }
        return $value
    }
    finally { $c.Close() }
}

$script:passed = 0
$script:failed = 0
function Test-Value([string]$Name, $Dax, $Sql) {
    $ok = if ($null -eq $Dax -or $null -eq $Sql) { $null -eq $Dax -and $null -eq $Sql }
          elseif ($Dax -is [string]) { $Dax -ceq [string]$Sql }
          else { [math]::Abs([double]$Dax - [double]$Sql) -lt 0.0001 }
    if ($ok) { $script:passed++ } else { $script:failed++ }
    $show = { param($v) if ($null -eq $v) { '(vuoto)' } elseif ($v -is [string]) { $v } else { [math]::Round([double]$v, 4) } }
    '{0,-3} {1,-44} DAX={2} SQL={3}' -f $(if ($ok) { 'OK' } else { 'KO' }), $Name, (& $show $Dax), (& $show $Sql)
}
function Test-Measure([string]$Name, [string]$Measure, [string]$Sql, [string]$Filter = '') {
    Test-Value $Name (Get-Dax "[$Measure]" $Filter) (Get-Sql $Sql)
}

# Basi delle interrogazioni SQL
$s = 'FROM rpt.Sales s JOIN rpt.Date d ON d.DateKey = s.DateKey JOIN rpt.Customer c ON c.CustomerKey = s.CustomerKey'
$o = 'FROM rpt.Orders o JOIN rpt.Date d ON d.DateKey = o.OrderDateKey'
$y2015 = 'Calendario[Anno] = 2015'
$perOrder = "SELECT OrderID, MAX(IsDelivered) AS Delivered, MAX(IsOnTime) AS OnTime, MAX(DaysToDelivery) AS Days, MAX(OrderDateKey) AS OrderDateKey FROM rpt.Orders GROUP BY OrderID"

'--- Vendite'
Test-Measure 'Fatturato netto' 'Fatturato netto' "SELECT SUM(s.NetAmount) $s"
Test-Measure 'Fatturato lordo' 'Fatturato lordo' "SELECT SUM(s.TotalAmount) $s"
Test-Measure 'Imposta' 'Imposta totale' "SELECT SUM(s.TaxAmount) $s"
Test-Measure 'Costo del venduto' 'Costo del venduto' "SELECT SUM(s.CostAmount) $s"
Test-Measure 'Margine' 'Margine' "SELECT SUM(s.Profit) $s"
Test-Measure 'Margine %' 'Margine %' "SELECT CAST(SUM(s.Profit) AS float) / SUM(s.NetAmount) $s"
Test-Measure 'Quantità venduta' 'Quantità venduta' "SELECT SUM(CAST(s.Quantity AS bigint)) $s"
Test-Measure 'Numero fatture' 'Numero fatture' "SELECT COUNT(DISTINCT s.InvoiceID) $s"
Test-Measure 'Valore medio fattura' 'Valore medio fattura' "SELECT CAST(SUM(s.NetAmount) AS float) / COUNT(DISTINCT s.InvoiceID) $s"
Test-Measure 'Clienti attivi' 'Clienti attivi' "SELECT COUNT(DISTINCT c.CustomerID) $s"
Test-Measure 'Fatturato 2015' 'Fatturato netto' "SELECT SUM(s.NetAmount) $s WHERE d.Year = 2015" $y2015

'--- Confronti temporali'
Test-Measure 'Anno precedente, 2015' 'Fatturato anno precedente' "SELECT SUM(s.NetAmount) $s WHERE d.Year = 2014" $y2015
Test-Measure 'Anno precedente, 2016 (gen-mag 2015)' 'Fatturato anno precedente' "SELECT SUM(s.NetAmount) $s WHERE d.Date BETWEEN '20150101' AND '20150531'" 'Calendario[Anno] = 2016'
Test-Value 'Anno precedente vuoto su più anni' (Get-Dax '[Fatturato anno precedente]') $null
Test-Measure 'Variazione % 2015' 'Variazione % anno precedente' "SELECT CAST(SUM(IIF(d.Year = 2015, s.NetAmount, 0)) AS float) / SUM(IIF(d.Year = 2014, s.NetAmount, 0)) - 1 $s" $y2015
Test-Measure 'Variazione margine % 2015 (punti)' 'Variazione margine % (punti)' "SELECT 100 * (CAST(SUM(IIF(d.Year = 2015, s.Profit, 0)) AS float) / SUM(IIF(d.Year = 2015, s.NetAmount, 0)) - CAST(SUM(IIF(d.Year = 2014, s.Profit, 0)) AS float) / SUM(IIF(d.Year = 2014, s.NetAmount, 0))) $s" $y2015
Test-Value 'Gruppo di calcolo su una misura qualsiasi' (Get-Dax '[Margine]' "'Confronto temporale'[Confronto] = `"Anno precedente`", $y2015") (Get-Sql "SELECT SUM(s.Profit) $s WHERE d.Year = 2014")
Test-Measure 'Da inizio anno, maggio 2016' 'Fatturato da inizio anno' "SELECT SUM(s.NetAmount) $s WHERE d.Year = 2016" 'Calendario[AnnoMese] = "2016-05"'
Test-Measure 'Ultimi 12 mesi nel 2016' 'Fatturato ultimi 12 mesi' "SELECT SUM(s.NetAmount) $s WHERE d.Date BETWEEN '20150601' AND '20160531'" 'Calendario[Anno] = 2016'
Test-Value 'Aggiornato al' (Get-Dax '[Aggiornato al]') (Get-Sql "SELECT 'Dati aggiornati al ' + CONVERT(char(10), MAX(d.Date), 103) $s")

'--- Analisi'
Test-Measure 'Territorio Southwest' 'Fatturato netto' "SELECT SUM(s.NetAmount) $s WHERE c.SalesTerritory = 'Southwest'" 'Cliente[Territorio] = "Southwest"'
Test-Measure 'Quota primi 10 clienti' 'Quota primi 10 clienti' "SELECT CAST((SELECT SUM(v) FROM (SELECT TOP (10) SUM(s.NetAmount) AS v $s GROUP BY c.CustomerName ORDER BY v DESC) t) AS float) / (SELECT SUM(NetAmount) FROM rpt.Sales)"
foreach ($pair in @(@('Clienti per l''80% del fatturato', 'c.CustomerName'), @('Prodotti per l''80% del fatturato', 's.ProductKey'))) {
    Test-Measure $pair[0] $pair[0] "WITH v AS (SELECT SUM(s.NetAmount) AS v $s GROUP BY $($pair[1])),
        t AS (SELECT v, SUM(v) OVER () AS tot, SUM(v) OVER (ORDER BY v DESC RANGE UNBOUNDED PRECEDING) - SUM(v) OVER (PARTITION BY v) AS prima FROM v)
        SELECT COUNT(*) FROM t WHERE prima < 0.8 * tot"
}
Test-Value 'Prodotti di classe A' (Get-Dax 'COUNTROWS(FILTER(Prodotto, Prodotto[Classe ABC] = "A"))') (Get-Sql "WITH v AS (SELECT ProductKey, SUM(NetAmount) AS v FROM rpt.Sales GROUP BY ProductKey),
    t AS (SELECT SUM(v) OVER (ORDER BY v DESC RANGE UNBOUNDED PRECEDING) / SUM(v) OVER () AS quota FROM v) SELECT COUNT(*) FROM t WHERE quota <= 0.8")

'--- Ordini e consegne'
Test-Measure 'Quantità ordinata' 'Quantità ordinata' "SELECT SUM(CAST(o.Quantity AS bigint)) $o"
Test-Measure '% quantità evasa' '% quantità evasa' "SELECT CAST(SUM(o.PickedQuantity) AS float) / SUM(o.Quantity) $o"
Test-Measure 'Numero ordini' 'Numero ordini' "SELECT COUNT(DISTINCT o.OrderID) $o"
Test-Measure 'Righe non evase' 'Righe non evase' "SELECT COUNT(*) $o WHERE o.PickedQuantity = 0"
Test-Measure '% ordini con backorder' '% ordini con backorder' "SELECT CAST(COUNT(DISTINCT IIF(o.HasBackorder = 1, o.OrderID, NULL)) AS float) / COUNT(DISTINCT o.OrderID) $o"
Test-Measure 'Ordini consegnati' 'Ordini consegnati' "SELECT SUM(Delivered) FROM ($perOrder) t"
Test-Measure 'Puntualità consegne' 'Puntualità consegne' "SELECT CAST(SUM(OnTime) AS float) / SUM(Delivered) FROM ($perOrder) t"
Test-Measure 'Puntualità 2015' 'Puntualità consegne' "SELECT CAST(SUM(OnTime) AS float) / SUM(Delivered) FROM ($perOrder) t WHERE OrderDateKey BETWEEN 20150101 AND 20151231" $y2015
Test-Measure 'Giorni medi di consegna' 'Giorni medi di consegna' "SELECT AVG(CAST(Days AS float)) FROM ($perOrder) t"
Test-Measure 'Consegne previste nel 2016 (relazione inattiva)' 'Quantità in consegna prevista' "SELECT SUM(Quantity) FROM rpt.Orders WHERE ExpectedDeliveryDateKey BETWEEN 20160101 AND 20161231" 'Calendario[Anno] = 2016'
Test-Measure 'Quantità consegnata nel 2015 (relazione inattiva)' 'Quantità consegnata' "SELECT SUM(PickedQuantity) FROM rpt.Orders WHERE DeliveryDateKey BETWEEN 20150101 AND 20151231" $y2015
Test-Value 'Fasce di ritardo: ordini oltre 7 giorni' (Get-Dax '[Numero ordini]' 'Ordini[Fascia di ritardo] = "Oltre 7 giorni"') (Get-Sql "SELECT COUNT(DISTINCT OrderID) FROM rpt.Orders WHERE DaysLate > 7")
Test-Measure 'Ritardi da residuo di backorder, 2015' 'Ritardi da residuo di backorder' "SELECT COUNT(DISTINCT o.OrderID) $o WHERE o.DaysLate > 0 AND o.IsBackorderResidual = 1 AND d.Year = 2015" $y2015
Test-Measure '% ritardi da backorder' '% ritardi da backorder' "SELECT CAST(COUNT(DISTINCT IIF(o.IsBackorderResidual = 1, o.OrderID, NULL)) AS float) / COUNT(DISTINCT o.OrderID) $o WHERE o.DaysLate > 0"

'--- Completezza del caricamento'
Test-Value 'Righe della tabella Vendite' (Get-Dax 'COUNTROWS(Vendite)') (Get-Sql 'SELECT COUNT(*) FROM rpt.Sales')
Test-Value 'Righe della tabella Ordini' (Get-Dax 'COUNTROWS(Ordini)') (Get-Sql 'SELECT COUNT(*) FROM rpt.Orders')

'--- Sicurezza'
$user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$southwest = Get-Sql "SELECT SUM(s.NetAmount) $s WHERE c.SalesTerritory = 'Southwest'"
$refresh = @{ refresh = @{ type = 'full'; objects = @(@{ database = $ModelName; table = 'Sicurezza' }) } }
function Set-TestMapping([bool]$Present) {
    $u = $user.Replace("'", "''")
    $query = "DELETE dw.SecurityUserTerritory WHERE UserName = N'$u';"
    if ($Present) { $query += " INSERT dw.SecurityUserTerritory (UserName, SalesTerritory) VALUES (N'$u', N'Southwest');" }
    $null = Get-Sql $query
    Invoke-Tmsl $Server $refresh
}
if (Get-Sql "SELECT COUNT(*) FROM dw.SecurityUserTerritory WHERE UserName = N'$($user.Replace("'", "''"))'" ) {
    Write-Warning "L'utente corrente ha già un territorio assegnato: prova della sicurezza saltata per non modificarlo."
}
else {
    try {
        Set-TestMapping $true
        Test-Value 'Responsabile di territorio: solo il suo' (Get-Dax '[Fatturato netto]' '' 'Roles=Responsabile di territorio') $southwest
        Test-Value 'Responsabile: anche gli ordini sono filtrati' (Get-Dax '[Numero ordini]' '' 'Roles=Responsabile di territorio') (Get-Sql "SELECT COUNT(DISTINCT o.OrderID) FROM rpt.Orders o JOIN rpt.Customer c ON c.CustomerKey = o.CustomerKey WHERE c.SalesTerritory = 'Southwest'")
        Test-Value 'Responsabile: vede solo le sue assegnazioni' (Get-Dax 'COUNTROWS(Sicurezza)' '' 'Roles=Responsabile di territorio') 1
        Test-Value 'Direzione: vede tutto' (Get-Dax '[Fatturato netto]' '' 'Roles=Direzione') (Get-Sql "SELECT SUM(NetAmount) FROM rpt.Sales")
    }
    finally { Set-TestMapping $false }
    Test-Value 'Utente senza assegnazioni: non vede nulla' (Get-Dax '[Fatturato netto]' '' 'Roles=Responsabile di territorio') $null
}

"`n$($script:passed) superati, $($script:failed) falliti"
if ($script:failed) { throw 'Verifiche non superate.' }
