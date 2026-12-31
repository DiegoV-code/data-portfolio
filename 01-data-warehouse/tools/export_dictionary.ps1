<#
.SYNOPSIS
    Genera docs/dizionario-dati.md dalle descrizioni (MS_Description) del database.
    Si ferma se una tabella o una colonna di dw ed etl non è descritta.
#>
[CmdletBinding()]
param(
    [string]$Server = 'localhost',
    [string]$Database = 'WWI_DWH',
    [string]$Out = ''
)
$ErrorActionPreference = 'Stop'
if (-not $Out) { $Out = Join-Path $PSScriptRoot '..\docs\dizionario-dati.md' }

$query = @'
SELECT s.name AS SchemaName, o.name AS ObjectName, o.type AS ObjectType,
       CAST(od.value AS nvarchar(1000)) AS ObjectDescription, c.name AS ColumnName,
       TYPE_NAME(c.user_type_id) + CASE
            WHEN TYPE_NAME(c.user_type_id) IN ('nvarchar', 'nchar') THEN CONCAT('(', c.max_length / 2, ')')
            WHEN TYPE_NAME(c.user_type_id) IN ('varchar', 'char') THEN CONCAT('(', c.max_length, ')')
            WHEN TYPE_NAME(c.user_type_id) = 'decimal' THEN CONCAT('(', c.precision, ',', c.scale, ')')
            WHEN TYPE_NAME(c.user_type_id) = 'datetime2' THEN CONCAT('(', c.scale, ')')
            ELSE '' END AS DataType,
       c.is_nullable AS IsNullable,
       CASE WHEN EXISTS (SELECT 1 FROM sys.indexes AS i JOIN sys.index_columns AS ic
                           ON ic.object_id = i.object_id AND ic.index_id = i.index_id
                         WHERE i.is_primary_key = 1 AND ic.object_id = c.object_id AND ic.column_id = c.column_id) THEN 'PK'
            ELSE ISNULL((SELECT TOP (1) 'FK ' + OBJECT_NAME(fk.referenced_object_id) FROM sys.foreign_key_columns AS fk
                         WHERE fk.parent_object_id = c.object_id AND fk.parent_column_id = c.column_id), '') END AS KeyInfo,
       CAST(cd.value AS nvarchar(1000)) AS ColumnDescription
FROM sys.objects AS o
JOIN sys.schemas AS s ON s.schema_id = o.schema_id
JOIN sys.columns AS c ON c.object_id = o.object_id
LEFT JOIN sys.extended_properties AS od ON od.class = 1 AND od.major_id = o.object_id AND od.minor_id = 0 AND od.name = N'MS_Description'
LEFT JOIN sys.extended_properties AS cd ON cd.class = 1 AND cd.major_id = o.object_id AND cd.minor_id = c.column_id AND cd.name = N'MS_Description'
WHERE (o.type = 'U' AND s.name IN ('dw', 'etl')) OR (o.type = 'V' AND s.name = 'rpt' AND cd.value IS NOT NULL)
ORDER BY IIF(o.type = 'V', 1, 0), s.name, o.name, c.column_id;
'@

$connection = New-Object System.Data.SqlClient.SqlConnection "Server=$Server;Database=$Database;Integrated Security=true;TrustServerCertificate=true"
$table = New-Object System.Data.DataTable
$null = (New-Object System.Data.SqlClient.SqlDataAdapter $query, $connection).Fill($table)

$missing = @($table.Rows | Where-Object { $_.ObjectType.Trim() -eq 'U' -and ($_.ObjectDescription -is [DBNull] -or $_.ColumnDescription -is [DBNull]) })
if ($missing) { throw "Manca la descrizione di: $(($missing | ForEach-Object { "$($_.SchemaName).$($_.ObjectName).$($_.ColumnName)" }) -join ', ')" }

$md = New-Object System.Collections.Generic.List[string]
$md.Add('# Dizionario dati')
$md.Add('')
$md.Add('Generato da `tools/export_dictionary.ps1` dalle proprietà estese del database: si modifica in `sql/08_documentation.sql`, non qui.')
$previous = ''
foreach ($row in $table.Rows) {
    $name = "$($row.SchemaName).$($row.ObjectName)"
    if ($name -ne $previous) {
        $previous = $name
        $md.Add('')
        $md.Add("## $name")
        $md.Add('')
        if ($row.ObjectType.Trim() -eq 'V') {
            $md.Add("$($row.ObjectDescription) Colonne calcolate:")
            $md.Add('')
            $md.Add('| Colonna | Tipo | Descrizione |')
            $md.Add('|---|---|---|')
        } else {
            $md.Add("$($row.ObjectDescription)")
            $md.Add('')
            $md.Add('| Colonna | Tipo | Null | Chiave | Descrizione |')
            $md.Add('|---|---|---|---|---|')
        }
    }
    $description = "$($row.ColumnDescription)".Replace('|', '\|')
    if ($row.ObjectType.Trim() -eq 'V') {
        $md.Add("| $($row.ColumnName) | $($row.DataType) | $description |")
    } else {
        $null_ = if ($row.IsNullable) { 'sì' } else { '' }
        $md.Add("| $($row.ColumnName) | $($row.DataType) | $null_ | $($row.KeyInfo) | $description |")
    }
}
[IO.File]::WriteAllText([IO.Path]::GetFullPath($Out), ($md -join "`n") + "`n", (New-Object System.Text.UTF8Encoding $false))
Write-Host "Scritto $Out"
