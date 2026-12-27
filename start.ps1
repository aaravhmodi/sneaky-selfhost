# Run Sneaky on this computer only (http://localhost:8096). Needs Docker Desktop. Started by start.bat.
# Does the same steps as setup.sh, without needing sh or openssl.
Set-Location $PSScriptRoot
function Stop-WithMessage($text) { Write-Host "`n$text" -ForegroundColor Yellow; exit 1 }
function Invoke-Compose { docker compose @args; if ($LASTEXITCODE) { Stop-WithMessage "Something failed (see above). Check that Docker Desktop is running, then start again." } }

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Start-Process 'https://www.docker.com/products/docker-desktop/'
    Stop-WithMessage 'Install Docker Desktop (the page just opened), open it once, then start Sneaky again.'
}
docker info --format '{{.ServerVersion}}' | Out-Null
if ($LASTEXITCODE) { Stop-WithMessage 'Open Docker Desktop, wait until it says it is running, then start Sneaky again.' }

if (-not (Test-Path .env)) {
    $bytes = New-Object byte[] 12
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $password = -join ($bytes | ForEach-Object { $_.ToString('x2') })
    [IO.File]::WriteAllText("$PSScriptRoot\.env", "TAILSCALE_IP=127.0.0.1`nPORT=8096`nSNEAKY_USER=me`nPASSWORD=$password`n")
}
$cfg = @{}
Get-Content .env | Where-Object { $_ -match '^\w+=' } | ForEach-Object { $k, $v = $_ -split '=', 2; $cfg[$k] = $v }
$env:SNEAKY_USER = $cfg.SNEAKY_USER

if (-not (Test-Path data\.ready)) {
    Write-Host 'First start: downloading and setting up. This can take several minutes.'
    New-Item -ItemType Directory -Force data\synapse, data\bridge | Out-Null
    if (-not (Test-Path data\synapse\homeserver.yaml)) {
        Invoke-Compose run --rm -e SYNAPSE_SERVER_NAME=localhost -e SYNAPSE_REPORT_STATS=no synapse generate
    }
    # first bridge run writes an example config and exits
    if (-not (Test-Path data\bridge\config.yaml)) { docker compose run --rm -T --no-deps bridge }
    function Set-Configuration {
        Invoke-Compose run --rm -T --no-deps --entrypoint chown bridge -R 1000:1000 /data
        Invoke-Compose run --rm -T --no-deps --user 1000:1000 -e SNEAKY_USER -v "$PSScriptRoot\data\bridge:/bridge" -v "$PSScriptRoot\configure.py:/configure.py:ro" --entrypoint python synapse /configure.py
    }
    Set-Configuration
    # second bridge run writes registration.yaml and exits
    if (-not (Test-Path data\bridge\registration.yaml)) { docker compose run --rm -T --no-deps bridge }
    Set-Configuration
}

Invoke-Compose up -d
Write-Host 'Waiting for Sneaky to be ready...'
$tries = 0
do {
    Start-Sleep -Seconds 2
    docker compose exec -T synapse curl -fs http://localhost:8008/health | Out-Null
    if ((++$tries) -ge 90) { Stop-WithMessage 'Sneaky did not come up. Run "docker compose logs" in this folder to see why.' }
} until ($LASTEXITCODE -eq 0)

if (-not (Test-Path data\.ready)) {
    Invoke-Compose exec -T synapse register_new_matrix_user -u $cfg.SNEAKY_USER -p $cfg.PASSWORD --no-admin --exists-ok -c /data/homeserver.yaml http://localhost:8008
    New-Item -ItemType File data\.ready | Out-Null
}

$url = "http://localhost:$($cfg.PORT)"
Set-Clipboard $cfg.PASSWORD
Write-Host "`nSneaky is running at $url" -ForegroundColor Green
Write-Host "Username: $($cfg.SNEAKY_USER)`nPassword: $($cfg.PASSWORD)   (copied: just paste it)"
Write-Host "When you are done, double-click stop.bat."
Start-Process $url
