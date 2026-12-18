# Inicia Vite do FitCoach.IA na porta 3000 (com preparacao segura da porta).

$ErrorActionPreference = 'Stop'

Write-Host 'Preparando ambiente de desenvolvimento FitCoach.IA...' -ForegroundColor Cyan

$utils = Join-Path $PSScriptRoot 'scripts\dev-port-3000.ps1'
if (-not (Test-Path $utils)) {
    Write-Host 'scripts/dev-port-3000.ps1 ausente.' -ForegroundColor Red
    exit 1
}
. $utils

# Permite parar PontoWebDesk API com UAC quando necessario (mesma maquina, porta 3000).
$portCode = Initialize-Port3000ForFitCoach -ProjectRoot $PSScriptRoot -AllowStopPontoWebDesk

if ($portCode -ne 0) {
    Write-Host ''
    Write-Host 'Abortando: FitCoach precisa da porta 3000 (http://localhost:3000).' -ForegroundColor Red
    if ($portCode -eq 2) {
        Write-Host 'Resolva o conflito acima e execute novamente: npm run dev' -ForegroundColor Yellow
    }
    Write-Host 'Atalho temporario: npm run dev:alt' -ForegroundColor Yellow
    exit $portCode
}

if (-not (Test-Port3000Free)) {
    Write-Host 'Porta 3000 ainda em LISTENING apos preparacao. Abortando.' -ForegroundColor Red
    exit 1
}

Write-Host 'Iniciando servidor de desenvolvimento...' -ForegroundColor Green
Write-Host 'URL: http://localhost:3000' -ForegroundColor Cyan
Write-Host ''

& npx vite --host 0.0.0.0 --port 3000 --strictPort
$viteExit = $LASTEXITCODE
if ($viteExit -ne 0) { exit $viteExit }
exit 0