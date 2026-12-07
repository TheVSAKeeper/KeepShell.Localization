param(
    # Rewrites the translation status tables in README.md and README.ru.md instead of failing when they are stale.
    [switch]$UpdateReadme
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$pluralOrder = 'zero', 'one', 'two', 'few', 'many', 'other'
$sourceTotal = 0
$translated = [System.Collections.Generic.SortedDictionary[string, int]]::new([StringComparer]::Ordinal)
$pluralForms = [System.Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)

# Returns the plural categories used by every .plural.* group of a catalog, in CLDR order, or '' without groups.
function Get-PluralForms($Catalog, [string]$Location) {
    $groups = [System.Collections.Generic.Dictionary[string, System.Collections.Generic.List[string]]]::new([StringComparer]::Ordinal)
    foreach ($key in $Catalog.Keys) {
        if ($key -cmatch '^(.+)\.plural\.([a-z]+)$') {
            if (!$groups.ContainsKey($Matches[1])) { $groups.Add($Matches[1], [System.Collections.Generic.List[string]]::new()) }
            $groups[$Matches[1]].Add($Matches[2])
        }
    }
    $forms = @($groups.Values | ForEach-Object { $set = $_; ($pluralOrder | Where-Object { $set -ccontains $_ }) -join ', ' } | Sort-Object -Unique)
    if ($forms.Count -gt 1) { throw "$Location must use the same .plural.* categories in every group. Found: $($forms -join ' | ')." }
    if ($forms.Count -eq 1) { return $forms[0] }
    return ''
}

function Merge-PluralForms([string]$Tag, [string]$Forms, [string]$Location) {
    if ($Forms -eq '') { return }
    if ($pluralForms.ContainsKey($Tag) -and $pluralForms[$Tag] -cne $Forms) {
        throw "$Location uses .plural.* categories $Forms, but other catalogs for $Tag use $($pluralForms[$Tag])."
    }
    $pluralForms[$Tag] = $Forms
}

function Read-Catalog([string]$Path, [switch]$LogFields) {
    try {
        $document = [System.Text.Json.JsonDocument]::Parse((Get-Content -Raw -Encoding utf8 -LiteralPath $Path))
        $catalog = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
        foreach ($entry in $document.RootElement.EnumerateObject()) {
            if ($catalog.ContainsKey($entry.Name)) { throw "Duplicate key '$($entry.Name)'." }
            if ($LogFields) {
                if ($entry.Name -cnotmatch '^(0|[1-9][0-9]*)$' -or ($entry.Name -as [int]) -eq $null) {
                    throw "Invalid event ID '$($entry.Name)'."
                }
                $fields = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
                foreach ($field in $entry.Value.EnumerateArray()) {
                    $name = $field.GetString()
                    if ($name -cnotmatch '^[@$]?[\p{L}\p{Nd}_.]+$' -or !$fields.Add($name)) {
                        throw "Invalid or duplicate field for event '$($entry.Name)'."
                    }
                }
                $catalog.Add($entry.Name, $fields)
            }
            else {
                if ($entry.Value.ValueKind -ne [System.Text.Json.JsonValueKind]::String) {
                    throw "Key '$($entry.Name)' must have a string value."
                }
                $catalog.Add($entry.Name, $entry.Value.GetString())
            }
        }
        return ,$catalog
    }
    catch {
        throw "$Path -- $($_.Exception.Message)"
    }
    finally {
        if ($null -ne $document) { $document.Dispose() }
    }
}

function Get-Fields([string]$Template, [string]$Location, [switch]$Log) {
    $placeholder = if ($Log) { '(?<field>[@$]?[\p{L}\p{Nd}_.]+)(?:,-?[0-9]+)?' }
                   else { '(?<field>[0-9]+) *(?:, *-?[0-9]+ *)?' }
    $tokens = [regex]::Matches($Template, "\G(?:[^{}]+|\{\{|\}\}|\{$placeholder(?::[^{}]*)?\})")
    $fields = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $length = 0
    foreach ($token in $tokens) {
        $length += $token.Length
        $field = $token.Groups['field']
        if ($field.Success) {
            $name = if ($Log) { $field.Value } else { ([int]$field.Value).ToString([cultureinfo]::InvariantCulture) }
            [void]$fields.Add($name)
        }
    }
    if ($length -ne $Template.Length) { throw "$Location has malformed placeholders or unescaped braces." }
    if (!$Log) {
        for ($index = 0; $index -lt $fields.Count; $index++) {
            if (!$fields.Contains($index.ToString([cultureinfo]::InvariantCulture))) {
                throw "$Location must number format arguments from {0} without gaps."
            }
        }
    }
    return ,$fields
}

function Get-StringKey([string]$Key, [string]$Location) {
    if (!$Key.Contains('.plural.')) { return $Key }
    if ($Key -cnotmatch '^(.+)\.plural\.(zero|one|two|few|many|other)$') {
        throw "$Location must use a supported .plural.<category> suffix."
    }
    return "$($Matches[1]).plural.*"
}

foreach ($project in 'KeepShell', 'KeepShell.Agents', 'KeepShell.Updates', 'KeepShell.Updates.Wpf') {
    $directory = Join-Path $root $project 'Localization'
    $english = Read-Catalog (Join-Path $directory 'Strings.json')
    $strings = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    foreach ($entry in $english.GetEnumerator()) {
        $location = "$project/Strings.json/$($entry.Key)"
        $key = Get-StringKey $entry.Key $location
        $fields = Get-Fields $entry.Value $location
        if ($strings.ContainsKey($key)) {
            if (!$fields.SetEquals($strings[$key])) { throw "$location must preserve the placeholders of the plural group." }
        }
        else {
            $strings.Add($key, $fields)
        }
    }
    Merge-PluralForms 'en' (Get-PluralForms $english "$project/Strings.json") "$project/Strings.json"
    $logFieldsPath = Join-Path $directory 'LogFields.json'
    $logs = if (Test-Path -LiteralPath $logFieldsPath) { Read-Catalog $logFieldsPath -LogFields }
    $sourceTotal += $strings.Count + $(if ($null -ne $logs) { $logs.Count } else { 0 })
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($file in Get-ChildItem -LiteralPath $directory -Filter '*.json' -File) {
        if ($file.Name -cin 'Strings.json', 'LogFields.json') { continue }
        if ($file.Name -cnotmatch '^(Strings|Logs)\.([A-Za-z0-9]+(?:-[A-Za-z0-9]+)*)\.json$') {
            throw "$($file.FullName) must be named Strings.<culture>.json or Logs.<culture>.json."
        }
        $isLog = $Matches[1] -eq 'Logs'
        $tag = [cultureinfo]::GetCultureInfo($Matches[2]).Name
        if (!$seen.Add("$isLog/$tag")) { throw "$project has duplicate catalogs for $tag." }
        if ($isLog -and $null -eq $logs) { throw "$project needs LogFields.json to validate log translations." }
        $expected = if ($isLog) { $logs } else { $strings }
        $translation = Read-Catalog $file.FullName
        $translatedKeys = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($entry in $translation.GetEnumerator()) {
            $location = "$project/$($file.Name)/$($entry.Key)"
            $key = if ($isLog) { $entry.Key } else { Get-StringKey $entry.Key $location }
            [void]$translatedKeys.Add($key)
            if (!$expected.ContainsKey($key)) { throw "$location is absent from the source catalog." }
            $fields = Get-Fields $entry.Value $location -Log:$isLog
            if (!$fields.SetEquals($expected[$key])) {
                throw "$location must preserve the placeholders from the source catalog."
            }
        }
        $translated[$tag] = $(if ($translated.ContainsKey($tag)) { $translated[$tag] } else { 0 }) + $translatedKeys.Count
        if (!$isLog) { Merge-PluralForms $tag (Get-PluralForms $translation "$project/$($file.Name)") "$project/$($file.Name)" }
        $missing = @($expected.Keys | Where-Object { !$translatedKeys.Contains($_) } | Sort-Object)
        if ($missing.Count -gt 0) {
            Write-Warning "$project/$($file.Name) is missing $($missing.Count) translations: $($missing -join ', ')"
        }
    }
}

# Percentages are floored so that a catalog with any missing key never shows 100%.
$rows = [System.Collections.Generic.List[object]]::new()
$rows.Add([pscustomobject]@{ Tag = 'en'; Percent = 100; Forms = $pluralForms['en'] })
foreach ($entry in $translated.GetEnumerator()) {
    $forms = if ($pluralForms.ContainsKey($entry.Key)) { $pluralForms[$entry.Key] } else { '' }
    $rows.Add([pscustomobject]@{ Tag = $entry.Key; Percent = [math]::Floor($entry.Value * 100 / $sourceTotal); Forms = $forms })
}

$readmes = @(
    @{ Path = 'README.md'; Header = '| Language | Translated | CLDR plural forms |'; Source = ' (source)' },
    @{ Path = 'README.ru.md'; Header = '| Язык | Переведено | Формы CLDR |'; Source = ' (исходный)' }
)
$start = '<!-- translation-status:start -->'
$end = '<!-- translation-status:end -->'
$stale = [System.Collections.Generic.List[string]]::new()
foreach ($readme in $readmes) {
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add($readme.Header)
    $lines.Add('| --- | ---: | --- |')
    foreach ($row in $rows) {
        $name = [cultureinfo]::GetCultureInfo($row.Tag).NativeName
        $source = if ($row.Tag -eq 'en') { $readme.Source } else { '' }
        $forms = if ($row.Forms) { "``$($row.Forms -replace ', ', '`, `')``" } else { '–' }
        $lines.Add("| $name (``$($row.Tag)``)$source | $($row.Percent)% | $forms |")
    }
    $path = Join-Path $root $readme.Path
    $text = Get-Content -Raw -Encoding utf8 -LiteralPath $path
    $newline = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $pattern = "(?s)$([regex]::Escape($start)).*?$([regex]::Escape($end))"
    if (![regex]::IsMatch($text, $pattern)) { throw "$($readme.Path) must contain $start and $end." }
    $block = (@($start) + $lines + @($end)) -join $newline
    $updated = [regex]::Replace($text, $pattern, { param($match) $block })
    if (($updated -replace "`r`n", "`n") -ceq ($text -replace "`r`n", "`n")) { continue }
    if ($UpdateReadme) {
        [System.IO.File]::WriteAllText($path, $updated, [System.Text.UTF8Encoding]::new($false))
        Write-Output "Updated the translation status in $($readme.Path)."
    }
    else {
        $stale.Add($readme.Path)
    }
}
if ($stale.Count -gt 0) {
    throw "The translation status is stale in $($stale -join ', '). Run pwsh -NoProfile -File ./scripts/check-catalogs.ps1 -UpdateReadme and commit the result."
}

Write-Output 'KeepShell catalogs validated.'
