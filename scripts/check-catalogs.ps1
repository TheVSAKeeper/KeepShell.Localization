$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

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
    $logFieldsPath = Join-Path $directory 'LogFields.json'
    $logs = if (Test-Path -LiteralPath $logFieldsPath) { Read-Catalog $logFieldsPath -LogFields }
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
        $missing = @($expected.Keys | Where-Object { !$translatedKeys.Contains($_) } | Sort-Object)
        if ($missing.Count -gt 0) {
            Write-Warning "$project/$($file.Name) is missing $($missing.Count) translations: $($missing -join ', ')"
        }
    }
}

Write-Output 'KeepShell catalogs validated.'
