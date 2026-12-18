param([switch]$Stop,[switch]$Rebuild)
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $state = Join-Path $PSScriptRoot 'preview.local'
    if (Test-Path $state) {
        $owned = Get-Content $state -Raw | ConvertFrom-Json
        foreach ($entry in $owned) {
            $process = Get-Process -Id $entry.id -ErrorAction SilentlyContinue
            if ($process -and $process.StartTime.ToFileTimeUtc().ToString() -eq $entry.created) {
                if (!$Stop) { throw 'Preview already running. Run .\preview.ps1 -Stop before restarting.' }
                Stop-Process -InputObject $process
            }
        }
    }
    if ($Stop) { Write-Host 'Preview stopped. All data retained.';return }
    foreach ($port in 3000,8137) {
        if (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) { throw "Port $port already in use." }
    }
    $python = Join-Path $PSScriptRoot '.venv\Scripts\python.exe'
    if (!(Test-Path $python)) {
        uv venv --python 3.12
        uv pip install -r backend/requirements.txt
        if ($LASTEXITCODE) {throw 'Dependency installation failed.'}
    }
    if (!(Test-Path preview.db)) {
        & $python catalog.py --preview
        if ($LASTEXITCODE) {throw 'Preview setup failed.'}
    }
    $env:API_URL='http://127.0.0.1:8137'
    if ($Rebuild -or !(Test-Path web/.next/BUILD_ID)) {
        if (!(Test-Path web/node_modules)) {npm ci --prefix web}
        npm run build --prefix web
        if ($LASTEXITCODE) {throw 'Frontend build failed.'}
    }
    $env:NABTA_MODE='preview'
    $env:APP_ORIGIN='http://127.0.0.1:3000'
    $api = Start-Process -FilePath $python -ArgumentList '-m','uvicorn','backend.main:app','--host','127.0.0.1','--port','8137' -PassThru -WindowStyle Hidden -RedirectStandardError api.log
    $web = Start-Process -FilePath node -WorkingDirectory "$PSScriptRoot\web" -ArgumentList 'node_modules/next/dist/bin/next','start','-H','127.0.0.1','-p','3000' -PassThru -WindowStyle Hidden -RedirectStandardError "$PSScriptRoot\web.log"
    @($api,$web) | ForEach-Object { [pscustomobject]@{id=$_.Id;created=$_.StartTime.ToFileTimeUtc().ToString()} } | ConvertTo-Json | Set-Content $state
    foreach ($attempt in 1..45) {
        try {
            if ((Invoke-RestMethod 'http://127.0.0.1:3000/api/v1/health' -TimeoutSec 2).preview) {
                Write-Host 'Open http://127.0.0.1:3000 · preview@nabta.local · see admin.local or use your existing password'
                return
            }
        } catch {}
        Start-Sleep -Seconds 1
    }
    throw 'Preview startup failed. Check api.log and web.log.'
} finally { Pop-Location }
