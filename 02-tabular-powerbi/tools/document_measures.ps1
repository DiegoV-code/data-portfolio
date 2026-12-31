<#
.SYNOPSIS
    Genera docs/misure-dax.md dal modello: nome, descrizione e formula di ogni misura.
#>
[CmdletBinding()]
param([string]$Out = '')
$ErrorActionPreference = 'Stop'
if (-not $Out) { $Out = Join-Path $PSScriptRoot '..\docs\misure-dax.md' }
$model = (Get-Content (Join-Path $PSScriptRoot '..\model\model.bim') -Raw -Encoding UTF8 | ConvertFrom-Json).model

$md = New-Object System.Collections.Generic.List[string]
$md.Add('# Misure DAX')
$md.Add('')
$md.Add('Generato da `tools/document_measures.ps1` a partire da `model/model.bim`. Le misure della cartella *Report* sono nascoste: servono ai visual.')

$group = $model.tables | Where-Object calculationGroup
$md.Add('')
$md.Add("## Gruppo di calcolo: $($group.name)")
$md.Add('')
$md.Add('| Voce | Descrizione |')
$md.Add('|---|---|')
foreach ($item in $group.calculationGroup.calculationItems) { $md.Add("| $($item.name) | $($item.description) |") }

foreach ($table in $model.tables | Where-Object measures) {
    $md.Add('')
    $md.Add("## Tabella $($table.name)")
    foreach ($folder in $table.measures | Group-Object displayFolder) {
        $md.Add('')
        $md.Add("### $($folder.Name)")
        $md.Add('')
        $md.Add('| Misura | Descrizione |')
        $md.Add('|---|---|')
        foreach ($m in $folder.Group) { $md.Add("| $($m.name) | $($m.description) |") }
        $md.Add('')
        $md.Add('<details><summary>Formule</summary>')
        $md.Add('')
        $md.Add('```dax')
        foreach ($m in $folder.Group) {
            $expression = @($m.expression)
            if ($expression.Count -eq 1) { $md.Add("$($m.name) = $($expression[0])") }
            else { $md.Add("$($m.name) ="); foreach ($line in $expression) { $md.Add("    $line") } }
            $md.Add('')
        }
        $md.RemoveAt($md.Count - 1)
        $md.Add('```')
        $md.Add('')
        $md.Add('</details>')
    }
}
[IO.File]::WriteAllText([IO.Path]::GetFullPath($Out), ($md -join "`n") + "`n", (New-Object System.Text.UTF8Encoding $false))
Write-Host "Scritto $Out"
