# Script PowerShell para matar processos na porta 3000
# Uso: .\kill-port-3000.ps1 [-Silent]

param(
    [switch]$Silent = $false
)

function Get-Port3000ListenerPids {
    $pids = @()
    try {
        $connections = Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue
        if ($connections) {
            $pids += $connections | ForEach-Object { $_.OwningProcess } | Sort-Object -Unique
        }
    } catch {
        # Fallback se Get-NetTCPConnection falhar (permissões)
    }
    if ($pids.Count -eq 0) {
        $line = netstat -ano | Select-String ':3000\s+.*LISTENING'
        foreach ($match in $line) {
            if ($match -match '\s+(\d+)\s*$') {
                $pids += [int]$Matches[1]
            }
        }
        $pids = $pids | Sort-Object -Unique
    }
    return $pids
}

function Test-Port3000Free {
    return (Get-Port3000ListenerPids).Count -eq 0
}

if (-not $Silent) {
    Write-Host "Verificando processos na porta 3000..." -ForegroundColor Yellow
}

$maxAttempts = 6
$attempt = 0
$lastPids = @()

while (-not (Test-Port3000Free) -and $attempt -lt $maxAttempts) {
    $attempt++
    $pids = Get-Port3000ListenerPids
    $lastPids = $pids

    foreach ($pidValue in $pids) {
        $process = Get-Process -Id $pidValue -ErrorAction SilentlyContinue
        $label = if ($process) { "$($process.ProcessName) (PID: $pidValue, Sessao: $($process.SessionId))" } else { "PID: $pidValue"
        }
        if (-not $Silent) {
            Write-Host "Encerrando: $label" -ForegroundColor Red
        }

        $stopped = $false
        try {
            Stop-Process -Id $pidValue -Force -ErrorAction Stop
            $stopped = $true
        } catch {
            # Processos na sessao 0 (servico/sistema) exigem elevacao
        }

        if (-not $stopped) {
            $taskkill = Start-Process -FilePath "taskkill.exe" -ArgumentList "/F", "/PID", $pidValue -Wait -PassThru -NoNewWindow
            if ($taskkill.ExitCode -eq 0) {
                $stopped = $true
            }
        }

        if (-not $Silent) {
            if ($stopped) {
                Write-Host "Processo $pidValue encerrado" -ForegroundColor Green
            } else {
                Write-Host "Nao foi possivel encerrar PID $pidValue (tente terminal como Administrador)" -ForegroundColor Yellow
            }
        }
    }

    Start-Sleep -Seconds 2
}

if (Test-Port3000Free) {
    if (-not $Silent) {
        Write-Host "Porta 3000 liberada!" -ForegroundColor Green
    }
    exit 0
}

if (-not $Silent) {
    Write-Host "" -ForegroundColor Red
    Write-Host "ERRO: a porta 3000 continua em uso." -ForegroundColor Red
    if ($lastPids.Count -gt 0) {
        Write-Host "PIDs ainda escutando: $($lastPids -join ', ')" -ForegroundColor Red
        Write-Host "Abra o PowerShell como Administrador e execute:" -ForegroundColor Yellow
        foreach ($p in $lastPids) {
            Write-Host "  taskkill /F /PID $p" -ForegroundColor Cyan
        }
        Write-Host "Ou encerre 'Node.js' na sessao do sistema no Gerenciador de Tarefas (aba Detalhes)." -ForegroundColor Yellow
        Write-Host "Alternativa: npm run dev:alt  (porta 3001)" -ForegroundColor Yellow
    }
}
exit 1