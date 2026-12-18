param([switch]$Stop,[switch]$Rebuild)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $state=Join-Path $PSScriptRoot 'oracle.local'
    if (Test-Path $state) {
        foreach($entry in (Get-Content $state -Raw | ConvertFrom-Json)) {
            $p=Get-Process -Id $entry.id -ErrorAction SilentlyContinue
            if($p -and $p.StartTime.ToFileTimeUtc().ToString() -eq $entry.created) {
                if(!$Stop){throw 'Nabta already running. Stop it before restarting.'}
                Stop-Process -InputObject $p
            }
        }
    }
    if($Stop){Write-Host 'Nabta stopped. The shared Oracle service remains running.';return}
    foreach($port in 3000,8137) {
        if(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue){throw "Port $port in use. Stop the previous application first."}
    }
    if(!(Test-Path nabta.local)){throw 'Missing local Oracle connection profile.'}
    if($env:NABTA_XE_CONTAINER) {
        if($env:NABTA_XE_CONTAINER -notmatch '^[a-zA-Z0-9][a-zA-Z0-9_.-]*$'){throw 'Invalid Oracle container name.'}
        docker start $env:NABTA_XE_CONTAINER
        if($LASTEXITCODE){throw 'Oracle container startup failed.'}
    } else {
        $engine = wsl.exe -d WMS-Oracle-XE -- docker inspect -f '{{.State.Running}}' wms-xe
        if($engine -ne 'true') {
            wsl.exe -d WMS-Oracle-XE -- service docker start
            wsl.exe -d WMS-Oracle-XE -- docker start wms-xe
            if($LASTEXITCODE){throw 'Oracle container startup failed.'}
        }
    }
    $env:API_URL='http://127.0.0.1:8137'
    if($Rebuild -or !(Test-Path web/.next/BUILD_ID)){
        npm run build --prefix web
        if($LASTEXITCODE){throw 'Web build failed.'}
    }
    $api=Start-Process -FilePath "$PSScriptRoot\.venv\Scripts\python.exe" -ArgumentList 'serve_oracle.py' -PassThru -WindowStyle Hidden -RedirectStandardError "$PSScriptRoot\oracle-api.log"
    $web=Start-Process -FilePath node -WorkingDirectory "$PSScriptRoot\web" -ArgumentList 'node_modules/next/dist/bin/next','start','-H','127.0.0.1','-p','3000' -PassThru -WindowStyle Hidden -RedirectStandardError "$PSScriptRoot\oracle-web.log"
    @($api,$web) | ForEach-Object { [pscustomobject]@{id=$_.Id;created=$_.StartTime.ToFileTimeUtc().ToString()} } | ConvertTo-Json | Set-Content $state
    foreach ($attempt in 1..180){
        if($api.HasExited -or $web.HasExited){throw 'Startup failed. Check oracle-api.log and oracle-web.log.'}
        try{
            $health=Invoke-RestMethod 'http://127.0.0.1:3000/api/v1/health' -TimeoutSec 3
            if($health.database -eq 'Oracle' -and !$health.preview){Write-Host "Nabta on Oracle $($health.version) $($health.service) at http://127.0.0.1:3000";return}
        } catch {}
        Start-Sleep -Seconds 1
    }
    throw 'Oracle readiness timeout. Check oracle-api.log and oracle-web.log.'
} finally { Pop-Location }
