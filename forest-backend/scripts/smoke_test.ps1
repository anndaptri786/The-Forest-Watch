# The Forest Watch — Mock API smoke test
# Verifies every PRD Section 5 endpoint + RBAC (admin/operator/ranger).
# Usage: powershell -ExecutionPolicy Bypass -File scripts\smoke_test.ps1

$ErrorActionPreference = "Stop"
$base = "http://127.0.0.1:8081"
$tmp = Join-Path $env:TEMP "forest_watch_smoke"
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
$pass = 0
$fail = 0

function Check($name, $condition, $detail) {
    if ($condition) {
        $script:pass++
        Write-Output "[PASS] $name - $detail"
    } else {
        $script:fail++
        Write-Output "[FAIL] $name - $detail"
    }
}

function Invoke-Api {
    param($Method, $Url, $Token, $BodyFile, $FormArgs, $OutFile)
    $args = @("-s", "-X", $Method, "-o", $OutFile, "-w", "%{http_code}", "--max-time", "15")
    if ($Token) { $args += @("-H", "Authorization: Bearer $Token") }
    if ($BodyFile) { $args += @("-H", "Content-Type: application/json", "-d", "@$BodyFile") }
    if ($FormArgs) { $args += $FormArgs }
    $code = & curl.exe @args $Url
    $body = $null
    if ((Test-Path $OutFile) -and (Get-Item $OutFile).Length -gt 0) {
        try { $body = Get-Content $OutFile -Raw | ConvertFrom-Json } catch { $body = $null }
    }
    return @{ Code = [int]$code; Body = $body }
}

# --- Readiness wait ---
$ready = $false
for ($i = 0; $i -lt 30; $i++) {
    try {
        $probe = & curl.exe -s --max-time 2 "$base/"
        if ($probe) { $ready = $true; break }
    } catch { }
    Start-Sleep -Milliseconds 500
}
if (-not $ready) {
    Write-Output "SERVER NOT READY at $base - start uvicorn first."
    exit 1
}

# --- [1] Health check ---
$r = Invoke-Api "GET" "$base/" $null $null $null (Join-Path $tmp "health.json")
Check "GET / (health)" ($r.Code -eq 200 -and $r.Body.status -eq "ok") "status=$($r.Code), service=$($r.Body.service)"

# --- [2] Login ---
$loginBody = Join-Path $tmp "login.json"
@{ badge_id = "Andi Putra"; pin = "456654" } | ConvertTo-Json | Set-Content $loginBody -Encoding UTF8
$r = Invoke-Api "POST" "$base/api/v1/auth/login" $null $loginBody $null (Join-Path $tmp "login_resp.json")
$token = $r.Body.access_token
Check "POST /auth/login" ($r.Code -eq 200 -and $token) "status=$($r.Code), ranger=$($r.Body.ranger.full_name), role=$($r.Body.ranger.role)"

# --- [3] Unauthorized access must be rejected ---
$r = Invoke-Api "GET" "$base/api/v1/hotspots" $null $null $null (Join-Path $tmp "unauth.json")
Check "GET /hotspots without token" ($r.Code -eq 401) "status=$($r.Code) (expected 401)"

# --- [4] Hotspot list ---
$r = Invoke-Api "GET" "$base/api/v1/hotspots?limit=5" $token $null $null (Join-Path $tmp "hotspots.json")
Check "GET /hotspots" ($r.Code -eq 200 -and $r.Body.Count -ge 1) "status=$($r.Code), returned=$($r.Body.Count), first=$($r.Body[0].hotspot_id) risk=$($r.Body[0].risk_level)"

# --- [5] Risk filter ---
$r = Invoke-Api "GET" "$base/api/v1/hotspots?risk=CRITICAL" $token $null $null (Join-Path $tmp "hotspots_critical.json")
$allCritical = $true
foreach ($item in $r.Body) { if ($item.risk_level -ne "CRITICAL") { $allCritical = $false } }
Check "GET /hotspots?risk=CRITICAL" ($r.Code -eq 200 -and $allCritical) "status=$($r.Code), count=$($r.Body.Count), all critical=$allCritical"

# --- [6] Satellite ingest (CRITICAL classification) ---
$ingestBody = Join-Path $tmp "ingest.json"
@{ latitude = -2.51234; longitude = 111.47777; brightness = 362.5; confidence = 92; satellite_source = "VIIRS-SNPP"; acquired_at = "2026-10-20T12:00:00Z"; external_id = "SMOKE-INGEST-0001" } | ConvertTo-Json | Set-Content $ingestBody -Encoding UTF8
$r = Invoke-Api "POST" "$base/api/v1/hotspots" $null $ingestBody $null (Join-Path $tmp "ingest_resp.json")
$newHotspotId = $r.Body.hotspot_id
Check "POST /hotspots (ingest)" ($r.Code -eq 201 -and $r.Body.risk_level -eq "CRITICAL" -and $r.Body.is_inside_geofence -eq $true) "status=$($r.Code), id=$newHotspotId, risk=$($r.Body.risk_level), area=$($r.Body.conservation_area)"

# --- [7] Idempotent ingest replay ---
$r = Invoke-Api "POST" "$base/api/v1/hotspots" $null $ingestBody $null (Join-Path $tmp "ingest_resp2.json")
Check "POST /hotspots replay same external_id" ($r.Code -eq 200 -and $r.Body.hotspot_id -eq $newHotspotId) "status=$($r.Code) (expected 200), same id=$($r.Body.hotspot_id -eq $newHotspotId)"

# --- [8] Ground-check report (multipart with photo) ---
$photo = Join-Path $tmp "ground_photo_01.jpg"
Add-Type -AssemblyName System.Drawing
$bmp = New-Object System.Drawing.Bitmap(640, 480)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::FromArgb(30, 60, 30))
$g.DrawString("THE FOREST WATCH - SMOKE TEST PHOTO", (New-Object System.Drawing.Font("Arial", 14)), [System.Drawing.Brushes]::White, 20, 40)
$g.DrawString("Lat: -2.534180  Lon: 111.452350", (New-Object System.Drawing.Font("Arial", 12)), [System.Drawing.Brushes]::Orange, 20, 80)
$bmp.Save($photo, [System.Drawing.Imaging.ImageFormat]::Jpeg)
$g.Dispose(); $bmp.Dispose()

$form = @(
    "-F", "client_id=smoke-test-0001",
    "-F", "latitude=-2.534180",
    "-F", "longitude=111.452350",
    "-F", "urgency_status=DARURAT_EVAKUASI",
    "-F", "description=Ditemukan titik api menyala, estimasi 0.5 hektar (smoke test).",
    "-F", "hotspot_id=$newHotspotId",
    "-F", "gps_accuracy_m=5.5",
    "-F", "estimated_area_m2=5000",
    "-F", "vegetation_type=Hutan gambut sekunder",
    "-F", "wind_direction=N",
    "-F", "water_access=MEDIUM",
    "-F", "photo_evidence=@$photo;type=image/jpeg"
)
$r = Invoke-Api "POST" "$base/api/v1/reports" $token $null $form (Join-Path $tmp "report_resp.json")
$reportId = $r.Body.report_id
Check "POST /reports (multipart)" ($r.Code -eq 201 -and $reportId -and $r.Body.status -eq "VERIFIED_ACTIVE_FIRE") "status=$($r.Code), report_id=$reportId, server_status=$($r.Body.status)"

# --- [9] Idempotent report replay (offline sync retry) ---
$form2 = @(
    "-F", "client_id=smoke-test-0001",
    "-F", "latitude=-2.534180",
    "-F", "longitude=111.452350",
    "-F", "urgency_status=DARURAT_EVAKUASI",
    "-F", "description=Ditemukan titik api menyala, estimasi 0.5 hektar (smoke test).",
    "-F", "photo_evidence=@$photo;type=image/jpeg"
)
$r = Invoke-Api "POST" "$base/api/v1/reports" $token $null $form2 (Join-Path $tmp "report_resp2.json")
Check "POST /reports replay same client_id" ($r.Code -eq 200 -and $r.Body.report_id -eq $reportId) "status=$($r.Code) (expected 200), same report_id=$($r.Body.report_id -eq $reportId)"

# --- [10] Report appears in list ---
$r = Invoke-Api "GET" "$base/api/v1/reports?ranger_id=Andi%20Putra" $token $null $null (Join-Path $tmp "reports.json")
$found = $false
foreach ($item in $r.Body) { if ($item.report_id -eq $reportId) { $found = $true } }
Check "GET /reports?ranger_id=" ($r.Code -eq 200 -and $found) "status=$($r.Code), count=$($r.Body.Count), new report found=$found"

# --- [11] Dashboard summary ---
$r = Invoke-Api "GET" "$base/api/v1/dashboard/summary" $token $null $null (Join-Path $tmp "summary.json")
Check "GET /dashboard/summary" ($r.Code -eq 200 -and $r.Body.total_hotspots -ge 1) "status=$($r.Code), hotspots=$($r.Body.total_hotspots), critical=$($r.Body.critical_alerts), reports=$($r.Body.total_reports), active_rangers=$($r.Body.active_rangers)"

# --- [12] Simulate hotspot (admin only; ranger must be rejected) ---
$adminLoginBody = Join-Path $tmp "admin_login.json"
@{ badge_id = "Admin"; pin = "123456" } | ConvertTo-Json | Set-Content $adminLoginBody -Encoding UTF8
$r = Invoke-Api "POST" "$base/api/v1/auth/login" $null $adminLoginBody $null (Join-Path $tmp "admin_login_resp.json")
$adminToken = $r.Body.access_token
Check "POST /auth/login (admin)" ($r.Code -eq 200 -and $adminToken -and $r.Body.ranger.role -eq "admin") "status=$($r.Code), role=$($r.Body.ranger.role)"

$simBody = Join-Path $tmp "sim.json"
@{ inside_geofence = $true; brightness = 355.0; confidence = 88 } | ConvertTo-Json | Set-Content $simBody -Encoding UTF8
$r = Invoke-Api "POST" "$base/api/v1/simulate/hotspot" $token $simBody $null (Join-Path $tmp "sim_forbidden.json")
Check "POST /simulate/hotspot as ranger forbidden" ($r.Code -eq 403) "status=$($r.Code) (expected 403)"
$r = Invoke-Api "POST" "$base/api/v1/simulate/hotspot" $adminToken $simBody $null (Join-Path $tmp "sim_resp.json")
Check "POST /simulate/hotspot (admin)" ($r.Code -eq 201 -and $r.Body.risk_level -eq "CRITICAL") "status=$($r.Code), id=$($r.Body.hotspot_id), risk=$($r.Body.risk_level), area=$($r.Body.conservation_area)"

# --- Summary ---
Write-Output ""
Write-Output "RESULT: $pass passed, $fail failed"
if ($fail -gt 0) { exit 1 }
