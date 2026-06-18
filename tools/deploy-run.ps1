$ErrorActionPreference = 'Stop'
$PSScriptRoot = Split-Path -Path $MyInvocation.MyCommand.Path
$logPath = Join-Path $PSScriptRoot 'deploy-run.log'
$projectRoot = Split-Path $PSScriptRoot

if (Test-Path $logPath) {
    Remove-Item $logPath -Force
}
Start-Transcript -Path $logPath -Force

$dockerExe = 'C:\Program Files\Docker\Docker\resources\bin\docker.exe'
$kindExe = Join-Path $PSScriptRoot 'kind.exe'
$kubectlExe = Join-Path $PSScriptRoot 'kubectl.exe'

Write-Host "Using docker: $dockerExe"
Write-Host "Using kind: $kindExe"
Write-Host "Using kubectl: $kubectlExe"
Write-Host "Project root: $projectRoot"

if (-not (Test-Path $dockerExe)) {
    Write-Host 'ERROR: docker.exe not found' -ForegroundColor Red
    Stop-Transcript
    exit 1
}
if (-not (Test-Path $kindExe)) {
    Write-Host 'ERROR: kind.exe not found' -ForegroundColor Red
    Stop-Transcript
    exit 1
}
if (-not (Test-Path $kubectlExe)) {
    Write-Host 'ERROR: kubectl.exe not found' -ForegroundColor Red
    Stop-Transcript
    exit 1
}

try {
    Write-Host 'Docker version:'
    & $dockerExe version

    Write-Host 'Checking docker daemon...'
    & $dockerExe info

    Write-Host 'Building Docker image...'
    & $dockerExe build --progress=plain -t app:latest $projectRoot

    if (-not (& $kindExe get clusters | Select-String -Quiet 'kind')) {
        Write-Host 'Creating Kind cluster...'
        & $kindExe create cluster --config (Join-Path $projectRoot 'kind-config.yaml')
    } else {
        Write-Host 'Kind cluster exists'
    }

    Write-Host 'Loading image into Kind...'
    & $kindExe load docker-image app:latest

    Write-Host 'Applying Kubernetes manifests...'
    & $kubectlExe apply -f (Join-Path $projectRoot 'k8s')

    Write-Host 'Pods:'
    & $kubectlExe get pods -n production -o wide

    Write-Host 'Services:'
    & $kubectlExe get svc -n production -o wide
}
finally {
    Stop-Transcript
}
