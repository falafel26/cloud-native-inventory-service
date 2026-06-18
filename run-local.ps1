$scriptRoot = Split-Path -Path $MyInvocation.MyCommand.Path
$tools = Join-Path $scriptRoot 'tools'

$dockerCommand = Get-Command docker -ErrorAction SilentlyContinue
$kubectlCommand = Get-Command kubectl -ErrorAction SilentlyContinue
$kindCommand = Get-Command kind -ErrorAction SilentlyContinue

if (-not $kubectlCommand) {
    $kubectlPath = Join-Path $tools 'kubectl.exe'
    if (Test-Path $kubectlPath) {
        $kubectlCommand = $kubectlPath
    }
}

if (-not $kindCommand) {
    $kindPath = Join-Path $tools 'kind.exe'
    if (Test-Path $kindPath) {
        $kindCommand = $kindPath
    }
}

$missing = @()
if (-not $dockerCommand) { $missing += 'docker' }
if (-not $kubectlCommand) { $missing += 'kubectl' }
if (-not $kindCommand) { $missing += 'kind' }

if ($missing.Count -gt 0) {
    Write-Host "Missing: $($missing -join ', ')" -ForegroundColor Red
    exit 1
}

$dockerDesktopPath = 'C:\Program Files\Docker\Docker\resources\bin\docker.exe'
$dockerPath = if ($dockerCommand -is [System.Management.Automation.CommandInfo]) { $dockerCommand.Path } elseif (Test-Path $dockerDesktopPath) { $dockerDesktopPath } else { $null }
$kubectlPath = if ($kubectlCommand -is [System.Management.Automation.CommandInfo]) { $kubectlCommand.Path } else { $kubectlCommand }
$kindPath = if ($kindCommand -is [System.Management.Automation.CommandInfo]) { $kindCommand.Path } else { $kindCommand }

if (-not $dockerPath) {
    Write-Host "Missing: docker" -ForegroundColor Red
    exit 1
}

Write-Host 'Building Docker image...'
& $dockerPath build -t app:latest app

if (-not (& $kindPath get clusters | Select-String -Quiet 'kind')) {
    Write-Host 'Creating Kind cluster...'
    & $kindPath create cluster --config kind-config.yaml
}

Write-Host 'Loading image into Kind...'
& $kindPath load docker-image app:latest

Write-Host 'Applying Kubernetes manifests...'
& $kubectlPath apply -f k8s/

Write-Host 'Resources:'
& $kubectlPath get pods -n production
& $kubectlPath get svc -n production

Write-Host 'Port-forwarding to localhost:8080 (ctrl+c to stop)'
& $kubectlPath port-forward svc/flask-app 8080:8080 -n production
