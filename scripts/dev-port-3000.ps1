# FitCoach.IA — utilitários porta 3000 (dev local)
# Dot-source: . "$PSScriptRoot\dev-port-3000.ps1"

$script:FitCoachProjectRoot = $null

function Set-FitCoachProjectRoot {
    param([string]$Root)
    $script:FitCoachProjectRoot = (Resolve-Path $Root).Path
}

function Get-Port3000ListenerPids {
    $pids = @()
    try {
        $connections = Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue
        if ($connections) {
            $pids += $connections | ForEach-Object { $_.OwningProcess } | Sort-Object -Unique
        }
    } catch { }

    if ($pids.Count -eq 0) {
        $lines = netstat -ano | Select-String ':3000\s+.*LISTENING'
        foreach ($match in $lines) {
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

function Get-ProcessPort3000Details {
    param([int]$ProcessId)

    $proc = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
    $cim = Get-CimInstance Win32_Process -Filter "ProcessId=$ProcessId" -ErrorAction SilentlyContinue
    $parentName = $null
  $parentPid = $cim.ParentProcessId
    if ($parentPid) {
        $parentCim = Get-CimInstance Win32_Process -Filter "ProcessId=$parentPid" -ErrorAction SilentlyContinue
        if ($parentCim) { $parentName = $parentCim.Name }
    }

    return [PSCustomObject]@{
        Pid          = $ProcessId
        ProcessName  = if ($proc) { $proc.ProcessName } else { $cim.Name }
        SessionId    = if ($proc) { $proc.SessionId } else { $null }
        CommandLine  = $cim.CommandLine
        ParentPid    = $parentPid
        ParentName   = $parentName
    }
}

function Test-IsFitCoachDevListener {
    param(
        [Parameter(Mandatory)]
        $Details
    )

    if (-not $script:FitCoachProjectRoot) { return $false }
    $root = $script:FitCoachProjectRoot
    $cmd = $Details.CommandLine
    if ([string]::IsNullOrWhiteSpace($cmd)) { return $false }

    $normalized = $cmd -replace '\\', '/'
    $rootNorm = ($root -replace '\\', '/').TrimEnd('/')
    if ($normalized -notlike "*$rootNorm*") { return $false }

    return (
        $normalized -match '(vite|node_modules[/\\]\.bin[/\\]vite)'
    )
}

function Test-IsPontoWebDeskListener {
    param($Details)
    if ($Details.ParentName -like 'PontoWebDeskServiceHost*') { return $true }
    if ($Details.ProcessName -eq 'node' -and $Details.SessionId -eq 0) {
        if ($Details.ParentName -like 'PontoWebDesk*') { return $true }
    }
    return $false
}

function Stop-ProcessTreeSafe {
    param([int]$ProcessId)

    $stopped = $false
    try {
        Stop-Process -Id $ProcessId -Force -ErrorAction Stop
        $stopped = $true
    } catch { }

    if (-not $stopped) {
        $tk = Start-Process -FilePath 'taskkill.exe' -ArgumentList '/F', '/PID', $ProcessId -Wait -PassThru -NoNewWindow -ErrorAction SilentlyContinue
        if ($tk -and $tk.ExitCode -eq 0) { $stopped = $true }
    }
    Start-Sleep -Milliseconds 800
    return $stopped
}

function Try-StopPontoWebDeskApiService {
    param([switch]$AllowElevation)

    $svcName = 'PontoWebDeskApi'
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if (-not $svc) { return $false }

    if ($svc.Status -eq 'Stopped') { return $true }

    try {
        Stop-Service -Name $svcName -Force -ErrorAction Stop
        Start-Sleep -Seconds 2
        return (Test-Port3000Free)
    } catch {
        if (-not $AllowElevation) { return $false }
    }

    if (-not $AllowElevation) { return $false }

    Write-Host 'Solicitando permissao de administrador para parar PontoWebDesk API (liberar porta 3000)...' -ForegroundColor Yellow
    $elev = Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -PassThru -ArgumentList @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-Command',
        "Stop-Service -Name $svcName -Force -ErrorAction Stop; Start-Sleep -Seconds 2"
    )
    Start-Sleep -Seconds 2
    return (Test-Port3000Free)
}

function Write-Port3000BlockedHelp {
    param($Details)

    Write-Host ''
    Write-Host 'Porta 3000 ocupada por outro aplicativo (nao e Vite do FitCoach.IA).' -ForegroundColor Red
    Write-Host "  PID: $($Details.Pid)  Processo: $($Details.ProcessName)  Sessao: $($Details.SessionId)" -ForegroundColor Red
    if ($Details.ParentName) {
        Write-Host "  Processo pai: $($Details.ParentName) (PID $($Details.ParentPid))" -ForegroundColor Red
    }
    if (Test-IsPontoWebDeskListener -Details $Details) {
        Write-Host ''
        Write-Host 'Detectado: servico PontoWebDesk API (porta 3000 padrao do PontoWebDesk).' -ForegroundColor Yellow
        Write-Host 'Opcoes:' -ForegroundColor Yellow
        Write-Host '  1) PowerShell como Administrador:  Stop-Service PontoWebDeskApi -Force' -ForegroundColor Cyan
        Write-Host '  2) Aceitar o prompt UAC ao rodar npm run dev (parada temporaria do servico)' -ForegroundColor Cyan
        Write-Host '  3) Alterar PORT do PontoWebDesk (ex.: 3010) no ambiente instalado' -ForegroundColor Cyan
    } else {
        Write-Host 'Encerre o processo manualmente ou use outra porta: npm run dev:alt' -ForegroundColor Yellow
    }
    Write-Host ''
}

<#
  Prepara porta 3000 para o FitCoach.
  Retorno: 0 = livre; 1 = falha generica; 2 = bloqueio externo
#>
function Initialize-Port3000ForFitCoach {
    param(
        [string]$ProjectRoot,
        [switch]$AllowStopPontoWebDesk,
        [switch]$Quiet
    )

    Set-FitCoachProjectRoot -Root $ProjectRoot

    if (Test-Port3000Free) { return 0 }

    $pids = Get-Port3000ListenerPids
    $fitCoachPids = @()
    $external = @()

    foreach ($listenerPid in $pids) {
        $details = Get-ProcessPort3000Details -ProcessId $listenerPid
        if (Test-IsFitCoachDevListener -Details $details) {
            $fitCoachPids += $listenerPid
        } else {
            $external += $details
        }
    }

    foreach ($listenerPid in $fitCoachPids) {
        if (-not $Quiet) {
            Write-Host "Encerrando Vite/Node anterior do FitCoach (PID $listenerPid)..." -ForegroundColor Yellow
        }
        $ok = Stop-ProcessTreeSafe -ProcessId $listenerPid
        if (-not $ok -and -not $Quiet) {
            Write-Host "Aviso: nao foi possivel encerrar PID $listenerPid" -ForegroundColor Yellow
        }
    }

    if (Test-Port3000Free) { return 0 }

    if ($external.Count -gt 0) {
        $first = $external[0]
        if ($AllowStopPontoWebDesk -and (Test-IsPontoWebDeskListener -Details $first)) {
            if (-not $Quiet) {
                Write-Host 'Conflito com PontoWebDesk na porta 3000 — tentando liberar para desenvolvimento FitCoach...' -ForegroundColor Yellow
            }
            $released = Try-StopPontoWebDeskApiService -AllowElevation
            if (Test-Port3000Free) { return 0 }
            if (-not $released) {
                Write-Port3000BlockedHelp -Details $first
                return 2
            }
        } else {
            if (-not $Quiet) { Write-Port3000BlockedHelp -Details $first }
            return 2
        }
    }

    if (-not (Test-Port3000Free)) { return 1 }
    return 0
}