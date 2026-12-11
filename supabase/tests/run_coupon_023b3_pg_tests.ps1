# Runner integração PostgreSQL — Fase 023-B.3 (banco isolado local)
param(
    [string]$DbName = "fitcoach_coupon_test_023b3",
    [string]$Psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe",
    [string]$PgHost = "localhost",
    [string]$PgUser = "postgres",
    [string]$RepoRoot = "D:\FitCoach.IA-main"
)

$ErrorActionPreference = "Stop"
Set-Location $RepoRoot

& $Psql -v ON_ERROR_STOP=1 -h $PgHost -U $PgUser -d postgres -c "DROP DATABASE IF EXISTS ${DbName};"
& $Psql -v ON_ERROR_STOP=1 -h $PgHost -U $PgUser -d postgres -c "CREATE DATABASE ${DbName};"

$conn = "postgresql://${PgUser}@${PgHost}/${DbName}"

& $Psql -v ON_ERROR_STOP=1 -d $conn -f "supabase/tests/coupon_023b3_bootstrap.sql"
$intExit = 0
& $Psql -v ON_ERROR_STOP=1 -d $conn -f "supabase/tests/coupon_023b3_integration.sql"
if ($LASTEXITCODE -ne 0) { $intExit = $LASTEXITCODE; throw "Integração coupon_023b3 falhou (exit $intExit)" }

& "$RepoRoot\supabase\tests\coupon_023b3_concurrent_last_slot.ps1" -DbName $DbName -Psql $Psql -PgHost $PgHost -PgUser $PgUser

Write-Host "ALL_COUPON_023B3_PG_TESTS_DONE"