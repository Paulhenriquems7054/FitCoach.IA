# Libera porta 3000 apenas para processos Vite/Node do FitCoach.IA (sem loop agressivo).
# Uso: .\kill-port-3000.ps1 [-Silent]

param(
    [switch]$Silent = $false
)

$utils = Join-Path $PSScriptRoot 'scripts\dev-port-3000.ps1'
if (-not (Test-Path $utils)) {
    Write-Host 'Arquivo scripts/dev-port-3000.ps1 ausente.' -ForegroundColor Red
    exit 1
}
. $utils

$code = Initialize-Port3000ForFitCoach -ProjectRoot $PSScriptRoot -Quiet:$Silent
if ($code -eq 0) {
    if (-not $Silent) {
        Write-Host 'Porta 3000 livre para o FitCoach.IA.' -ForegroundColor Green
    }
    exit 0
}

if (-not $Silent) {
    if ($code -eq 2) {
        Write-Host 'Nenhum processo do FitCoach foi encerrado (ocupante externo ou sem permissao).' -ForegroundColor Red
    } else {
        Write-Host 'Nao foi possivel confirmar porta 3000 livre.' -ForegroundColor Red
    }
    Write-Host 'Alternativa: npm run dev:alt (porta 3001)' -ForegroundColor Yellow
}
exit $code