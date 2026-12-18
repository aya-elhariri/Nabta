param([switch]$Originals)
$ErrorActionPreference = 'Stop'
$base = $PSScriptRoot
$manifest = 'distribution.sha256'
if ($Originals) {
    $base = Split-Path $PSScriptRoot -Parent
    $manifest = 'original.sha256'
}
$expected = Get-Content -LiteralPath (Join-Path $PSScriptRoot "docs/$manifest")
foreach ($line in $expected) {
    $hash, $relative = $line -split '  ',2
    $file = Join-Path $base ($relative.Replace('\','/'))
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $hash) {
        throw "Checksum mismatch in $relative"
    }
}
Write-Host "$($expected.Count) files match $manifest"
