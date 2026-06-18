@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
set "TOOLS_DIR=%SCRIPT_DIR%tools"

where docker >nul 2>&1
if errorlevel 1 (
  if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" (
    set "DOCKER=%ProgramFiles%\Docker\Docker\resources\bin\docker.exe"
  ) else (
    echo Docker not found in PATH or Docker Desktop install location.
    exit /b 1
  )
) else (
  set "DOCKER=docker"
)

where kubectl >nul 2>&1
if errorlevel 1 (
  if exist "%TOOLS_DIR%\kubectl.exe" (
    set "KUBECTL=%TOOLS_DIR%\kubectl.exe"
  ) else (
    echo kubectl not found in PATH or tools folder.
    exit /b 1
  )
) else (
  set "KUBECTL=kubectl"
)

where kind >nul 2>&1
if errorlevel 1 (
  if exist "%TOOLS_DIR%\kind.exe" (
    set "KIND=%TOOLS_DIR%\kind.exe"
  ) else (
    echo kind not found in PATH or tools folder.
    exit /b 1
  )
) else (
  set "KIND=kind"
)

echo Building Docker image...
%docker% build -t app:latest app

echo Checking Kind cluster...
%KIND% get clusters | findstr /r /c:"kind" >nul 2>&1
if errorlevel 1 (
  echo Creating Kind cluster...
  %KIND% create cluster --config kind-config.yaml
)

echo Loading image into Kind...
%KIND% load docker-image app:latest

echo Applying Kubernetes manifests...
%KUBECTL% apply -f k8s/

echo Resources:
%KUBECTL% get pods -n production
%KUBECTL% get svc -n production

echo Port-forwarding to localhost:8080
%KUBECTL% port-forward svc/flask-app 8080:8080 -n production
