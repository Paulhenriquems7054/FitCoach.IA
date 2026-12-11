# Concorrência real (2 conexões) — último uso de LASTSLOT (023-B.3)
param(
    [string]$DbName = "fitcoach_coupon_test_023b3",
    [string]$Psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe",
    [string]$PgHost = "localhost",
    [string]$PgUser = "postgres"
)

$ErrorActionPreference = "Stop"
$conn = "postgresql://${PgUser}@${PgHost}/${DbName}"

$sqlA = @"
SELECT test_set_auth('11111111-1111-1111-1111-111111111111');
SELECT public.validate_and_apply_coupon('LASTSLOT', '11111111-1111-1111-1111-111111111111');
"@

$sqlB = @"
SELECT pg_sleep(0.15);
SELECT test_set_auth('22222222-2222-2222-2222-222222222222');
SELECT public.validate_and_apply_coupon('LASTSLOT', '22222222-2222-2222-2222-222222222222');
"@

$outA = Join-Path $env:TEMP "coupon_concurrent_a.txt"
$outB = Join-Path $env:TEMP "coupon_concurrent_b.txt"

$jobA = Start-Job -ScriptBlock {
    param($Psql, $Conn, $Sql, $Out)
    & $Psql -v ON_ERROR_STOP=1 -d $Conn -c $Sql *> $Out
} -ArgumentList $Psql, $conn, $sqlA, $outA

Start-Sleep -Milliseconds 50

$jobB = Start-Job -ScriptBlock {
    param($Psql, $Conn, $Sql, $Out)
    & $Psql -v ON_ERROR_STOP=1 -d $Conn -c $Sql *> $Out
} -ArgumentList $Psql, $conn, $sqlB, $outB

Wait-Job $jobA, $jobB | Out-Null
Receive-Job $jobA, $jobB | Out-Null

$bodyA = Get-Content $outA -Raw
$bodyB = Get-Content $outB -Raw

$check = (& $Psql -v ON_ERROR_STOP=1 -d $conn -t -A -c "SELECT current_uses FROM public.coupons WHERE code = 'LASTSLOT';").Trim()
$links = (& $Psql -v ON_ERROR_STOP=1 -d $conn -t -A -c "SELECT COUNT(*) FROM public.user_coupon_links WHERE coupon_id = 'a0000005-0000-0000-0000-000000000005';").Trim()

Write-Host "OUT_A:" $bodyA
Write-Host "OUT_B:" $bodyB
Write-Host "current_uses=$check links=$links"

if ([int]$check -ne 1 -or [int]$links -ne 1) {
    throw "TEST_FAIL concorrência: esperado current_uses=1 e 1 vínculo"
}

Write-Host "COUPON_023B3_CONCURRENT_OK"