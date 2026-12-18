$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $inputs = @(Get-ChildItem -LiteralPath 04_SQL -Recurse -File -Force) + @(Get-Item -LiteralPath logo.png)
    $actual = $inputs | Get-FileHash -Algorithm SHA256 |
        ForEach-Object {"$($_.Hash)  $([IO.Path]::GetRelativePath($PWD,$_.Path))"} | Sort-Object
    $diff = Compare-Object (Get-Content "$PSScriptRoot/docs/original.sha256") $actual
    if ($diff) { $diff | Format-Table; throw 'Original file manifest does not match.' }
    Write-Host "$($actual.Count) original file checksums match."
} finally { Pop-Location }
