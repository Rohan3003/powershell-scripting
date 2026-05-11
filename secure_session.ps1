# ============================================================
#  Secure-WorkSession.ps1
#  Run as Administrator for full functionality
#  Usage: .\Secure-WorkSession.ps1           (Enable all)
#         .\Secure-WorkSession.ps1 -Undo     (Restore all)
#         .\Secure-WorkSession.ps1 -Select   (Choose what to apply)
# ============================================================

param(
    [switch]$Undo,
    [switch]$Select
)

# --- Helpers ------------------------------------------------
function Write-Header {
    Clear-Host
    Write-Host ""
    Write-Host "  ███████╗███████╗ ██████╗██╗   ██╗██████╗ ███████╗" -ForegroundColor Cyan
    Write-Host "  ██╔════╝██╔════╝██╔════╝██║   ██║██╔══██╗██╔════╝" -ForegroundColor Cyan
    Write-Host "  ███████╗█████╗  ██║     ██║   ██║██████╔╝█████╗  " -ForegroundColor Cyan
    Write-Host "  ╚════██║██╔══╝  ██║     ██║   ██║██╔══██╗██╔══╝  " -ForegroundColor Cyan
    Write-Host "  ███████║███████╗╚██████╗╚██████╔╝██║  ██║███████╗" -ForegroundColor Cyan
    Write-Host "  ╚══════╝╚══════╝ ╚═════╝ ╚═════╝ ╚═╝  ╚═╝╚══════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "         Work Session Security Script" -ForegroundColor White
    Write-Host "  ─────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ""
}

function Write-Status($msg, $status, $color) {
    $pad = 52 - $msg.Length
    Write-Host "  $msg" -NoNewline
    Write-Host (" " * [Math]::Max($pad,1)) -NoNewline
    Write-Host "[$status]" -ForegroundColor $color
}

function Is-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Require-Admin {
    if (-not (Is-Admin)) {
        Write-Host "  [!] Some actions require Administrator rights." -ForegroundColor Yellow
        Write-Host "      Re-run: Right-click PowerShell → Run as Administrator" -ForegroundColor DarkGray
        Write-Host ""
    }
}

# ============================================================
#  ACTION FUNCTIONS
# ============================================================

# 1. Bluetooth
function Set-Bluetooth($enable) {
    $bt = Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($bt) {
        if ($enable) { Enable-PnpDevice  -InstanceId $bt.InstanceId -Confirm:$false -ErrorAction SilentlyContinue }
        else         { Disable-PnpDevice -InstanceId $bt.InstanceId -Confirm:$false -ErrorAction SilentlyContinue }
        Write-Status "Bluetooth" $(if($enable){"ENABLED"}else{"DISABLED"}) $(if($enable){"Green"}else{"Red"})
    } else {
        Write-Status "Bluetooth" "NOT FOUND" "DarkGray"
    }
}

# 2. Wi-Fi (optional — keep on by default, can toggle)
function Set-WiFi($enable) {
    $adapter = Get-NetAdapter | Where-Object { $_.Name -match "Wi-Fi|Wireless" } | Select-Object -First 1
    if ($adapter) {
        if ($enable) { Enable-NetAdapter  -Name $adapter.Name -Confirm:$false -ErrorAction SilentlyContinue }
        else         { Disable-NetAdapter -Name $adapter.Name -Confirm:$false -ErrorAction SilentlyContinue }
        Write-Status "Wi-Fi Adapter" $(if($enable){"ENABLED"}else{"DISABLED"}) $(if($enable){"Green"}else{"Red"})
    } else {
        Write-Status "Wi-Fi Adapter" "NOT FOUND" "DarkGray"
    }
}

# 3. Lock screen timeout (set to 5 min)
function Set-LockTimeout($seconds) {
    powercfg /change standby-timeout-ac $([math]::Ceiling($seconds/60)) 2>$null
    powercfg /change monitor-timeout-ac $([math]::Ceiling($seconds/60)) 2>$null
    Write-Status "Screen lock timeout" "$([math]::Ceiling($seconds/60)) min" "Cyan"
}

# 4. Firewall — enable all profiles
function Set-Firewall($enable) {
    $profiles = "Domain","Public","Private"
    foreach ($p in $profiles) {
        Set-NetFirewallProfile -Profile $p -Enabled $enable -ErrorAction SilentlyContinue
    }
    Write-Status "Windows Firewall (all profiles)" $(if($enable){"ON"}else{"OFF"}) $(if($enable){"Green"}else{"Red"})
}

# 5. Clipboard history — disable to stop sensitive data leaking
function Set-ClipboardHistory($enable) {
    $val = if ($enable) { 1 } else { 0 }
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Clipboard" -Name "EnableClipboardHistory" -Value $val -Type DWord -Force -ErrorAction SilentlyContinue
    Write-Status "Clipboard history" $(if($enable){"ENABLED"}else{"DISABLED"}) $(if($enable){"Green"}else{"Red"})
}

# 6. Remote Desktop — disable
function Set-RDP($enable) {
    $val = if ($enable) { 0 } else { 1 }   # fDenyTSConnections: 1 = deny (disabled)
    Set-ItemProperty -Path "HKLM:\System\CurrentControlSet\Control\Terminal Server" `
        -Name "fDenyTSConnections" -Value $val -Type DWord -Force -ErrorAction SilentlyContinue
    Write-Status "Remote Desktop (RDP)" $(if($enable){"ENABLED"}else{"DISABLED"}) $(if($enable){"Green"}else{"Red"})
}

# 7. Location services — disable
function Set-Location($enable) {
    $val = if ($enable) { 1 } else { 0 }
    $path = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location"
    $strVal = if ($enable) { "Allow" } else { "Deny" }
    Set-ItemProperty -Path $path -Name "Value" -Value $strVal -ErrorAction SilentlyContinue
    Write-Status "Location Services" $(if($enable){"ENABLED"}else{"DISABLED"}) $(if($enable){"Green"}else{"Red"})
}

# 8. NFC (if device present)
function Set-NFC($enable) {
    $nfc = Get-PnpDevice | Where-Object { $_.FriendlyName -match "NFC|Near Field" } | Select-Object -First 1
    if ($nfc) {
        if ($enable) { Enable-PnpDevice  -InstanceId $nfc.InstanceId -Confirm:$false -ErrorAction SilentlyContinue }
        else         { Disable-PnpDevice -InstanceId $nfc.InstanceId -Confirm:$false -ErrorAction SilentlyContinue }
        Write-Status "NFC" $(if($enable){"ENABLED"}else{"DISABLED"}) $(if($enable){"Green"}else{"Red"})
    } else {
        Write-Status "NFC" "NOT FOUND" "DarkGray"
    }
}

# 9. Autorun/Autoplay — disable (USB attacks)
function Set-AutoPlay($enable) {
    $val = if ($enable) { 0 } else { 255 }
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers" `
        -Name "DisableAutoplay" -Value $(if($enable){0}else{1}) -Type DWord -Force -ErrorAction SilentlyContinue
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\IniFileMapping\Autorun.inf" `
        -Name "(Default)" -Value "@SYS:DoesNotExist" -Force -ErrorAction SilentlyContinue
    Write-Status "AutoPlay / AutoRun" $(if($enable){"ENABLED"}else{"DISABLED"}) $(if($enable){"Green"}else{"Red"})
}

# 10. DNS over HTTPS (set Cloudflare secure DNS)
function Set-SecureDNS($enable) {
    if ($enable) {
        $adapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" }
        foreach ($a in $adapters) {
            Set-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex `
                -ServerAddresses ("1.1.1.1","1.0.0.1") -ErrorAction SilentlyContinue
        }
        Write-Status "DNS → Cloudflare (1.1.1.1)" "SECURE" "Green"
    } else {
        $adapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" }
        foreach ($a in $adapters) {
            Set-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -ResetServerAddresses -ErrorAction SilentlyContinue
        }
        Write-Status "DNS" "RESET TO DEFAULT" "Yellow"
    }
}

# 11. Lock screen immediately
function Lock-Now {
    Write-Status "Locking screen now" "DONE" "Cyan"
    Start-Sleep -Seconds 1
    rundll32.exe user32.dll,LockWorkStation
}

# ============================================================
#  MENUS
# ============================================================

function Run-All($securing) {
    Write-Host "  $(if($securing){'🔒 Securing'}else{'🔓 Restoring'}) your system..." -ForegroundColor $(if($securing){"Yellow"}else{"Green"})
    Write-Host "  ─────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ""

    Set-Bluetooth       (-not $securing)
    Set-Firewall        $true               # Always keep firewall ON
    Set-ClipboardHistory(-not $securing)
    Set-RDP             (-not $securing)
    Set-Location        (-not $securing)
    Set-NFC             (-not $securing)
    Set-AutoPlay        (-not $securing)
    Set-LockTimeout     300                 # 5 min lock
    Set-SecureDNS       $securing

    Write-Host ""
    Write-Host "  ─────────────────────────────────────────────────" -ForegroundColor DarkGray

    if ($securing) {
        Write-Host ""
        Write-Host "  ✅  System secured for work session!" -ForegroundColor Green
        Write-Host "  💡  Run with -Undo to restore defaults." -ForegroundColor DarkGray
        Write-Host ""
        $lock = Read-Host "  Lock screen now? (y/n)"
        if ($lock -eq "y") { Lock-Now }
    } else {
        Write-Host ""
        Write-Host "  ✅  System restored to normal settings." -ForegroundColor Green
        Write-Host ""
    }
}

function Run-Select {
    $options = @(
        "Disable Bluetooth",
        "Disable NFC",
        "Enable Firewall (all profiles)",
        "Disable Clipboard History",
        "Disable Remote Desktop (RDP)",
        "Disable Location Services",
        "Disable AutoPlay / AutoRun",
        "Set Screen Lock → 5 min",
        "Switch DNS to Cloudflare (1.1.1.1)",
        "Lock Screen Now"
    )

    Write-Host "  Select actions (comma-separated numbers, e.g. 1,3,5):" -ForegroundColor Yellow
    Write-Host ""
    for ($i = 0; $i -lt $options.Count; $i++) {
        Write-Host ("  [{0,2}]  {1}" -f ($i+1), $options[$i]) -ForegroundColor White
    }
    Write-Host ""
    $input = Read-Host "  Your choice"
    $choices = $input -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ -match "^\d+$" }

    Write-Host ""
    Write-Host "  Applying selected actions..." -ForegroundColor Yellow
    Write-Host "  ─────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ""

    foreach ($c in $choices) {
        switch ($c) {
            "1"  { Set-Bluetooth $false }
            "2"  { Set-NFC $false }
            "3"  { Set-Firewall $true }
            "4"  { Set-ClipboardHistory $false }
            "5"  { Set-RDP $false }
            "6"  { Set-Location $false }
            "7"  { Set-AutoPlay $false }
            "8"  { Set-LockTimeout 300 }
            "9"  { Set-SecureDNS $true }
            "10" { Lock-Now }
        }
    }

    Write-Host ""
    Write-Host "  ✅  Selected actions applied." -ForegroundColor Green
    Write-Host ""
}

# ============================================================
#  ENTRY POINT
# ============================================================

Write-Header
Require-Admin

if ($Undo) {
    Run-All $false
} elseif ($Select) {
    Run-Select
} else {
    Run-All $true
}