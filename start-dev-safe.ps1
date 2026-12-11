# Script seguro para iniciar dev server
# Libera porta 3000 antes de iniciar

Write-Host "Preparando ambiente de desenvolvimento..." -ForegroundColor Cyan

# Executar script de limpeza de porta
& "$PSScriptRoot\kill-port-3000.ps1" -Silent
$killExit = $LASTEXITCODE
if ($killExit -ne 0) {
    & "$PSScriptRoot\kill-port-3000.ps1"
    $killExit = $LASTEXITCODE
}

if ($killExit -ne 0) {
    Write-Host ""
    Write-Host "Nao foi possivel liberar a porta 3000. Abortando." -ForegroundColor Red
    Write-Host "Use: npm run dev:alt   (Vite na porta 3001)" -ForegroundColor Yellow
    exit 1
}

Start-Sleep -Seconds 1

$stillBusy = netstat -ano | Select-String ':3000\s+.*LISTENING'
if ($stillBusy) {
    Write-Host "Porta 3000 ainda ocupada apos limpeza." -ForegroundColor Red
    Write-Host "Use: npm run dev:alt   ou PowerShell como Administrador + npm run kill:ports" -ForegroundColor Yellow
    exit 1
}

Write-Host "Iniciando servidor de desenvolvimento..." -ForegroundColor Green
Write-Host "URL: http://localhost:3000" -ForegroundColor Cyan
Write-Host ""

npx vite --host 0.0.0.0 --port 3000

