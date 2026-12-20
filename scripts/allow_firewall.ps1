# Izinkan port server (default 8081) untuk HP di WiFi (Windows).
# Skrip ini meminta izin Administrator sekali, lalu menambahkan aturan firewall.
param(
    [int]$Port = 8081,
    [switch]$NoPause
)
$ErrorActionPreference = 'Stop'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "Meminta izin Administrator (klik Yes pada jendela UAC)..."
    $argList = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Port $Port"
    if ($NoPause) { $argList += " -NoPause" }
    Start-Process powershell -Verb RunAs -ArgumentList $argList
    exit
}

$ruleName = "The Forest Watch Server $Port"
Write-Host "Mengizinkan port $Port di Windows Firewall..."
try {
    $existing = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort $Port -Action Allow -Profile Any | Out-Null
    } else {
        Set-NetFirewallRule -DisplayName $ruleName -Enabled True -Profile Any -Action Allow
    }
    # WiFi rumah sering terdeteksi sebagai "Public". Di profil Public,
    # Windows memblokir Python (aturan Block) dan permintaan dari HP akan
    # menggantung. Ubah jaringan WiFi aktif menjadi Private agar aman untuk
    # server lokal dan aturan Allow Python berlaku.
    $wifiProfiles = @(Get-NetConnectionProfile | Where-Object {
        $_.InterfaceAlias -match 'Wi-?Fi|Wireless|WLAN'
    })
    foreach ($profile in $wifiProfiles) {
        if ($profile.NetworkCategory -ne 'Private') {
            Set-NetConnectionProfile -InterfaceIndex $profile.InterfaceIndex -NetworkCategory Private
            Write-Host "WiFi '$($profile.Name)' diubah dari Public ke Private."
        }
    }

    Write-Host ""
    Write-Host "BERHASIL: port $Port diizinkan dan WiFi diset Private." -ForegroundColor Green
    Write-Host "Jalankan server seperti biasa, lalu coba lagi dari HP:"
    Write-Host "  http://<alamat-server>:$Port/api/v1/health"
} catch {
    Write-Host ""
    Write-Host "GAGAL: $($_.Exception.Message)" -ForegroundColor Red
}
if (-not $NoPause) {
    Write-Host ""
    Read-Host "Tekan Enter untuk menutup"
}
