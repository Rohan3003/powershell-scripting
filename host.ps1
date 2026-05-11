# ===============================
# WinRM / PSRemoting Host Setup
# ===============================

Write-Host "=== Configuring WinRM for Remote Access ===" -ForegroundColor Cyan

# 1. Enable PowerShell Remoting (core step)
Write-Host "`n[1/6] Enabling PowerShell Remoting..."
Enable-PSRemoting -Force

# 2. Ensure WinRM service is running
Write-Host "[2/6] Configuring WinRM service..."
Set-Service -Name WinRM -StartupType Automatic
Start-Service -Name WinRM

# 3. Create/verify WinRM listener
Write-Host "[3/6] Ensuring WinRM listener exists..."
$listener = winrm enumerate winrm/config/listener
if (-not $listener) {
    winrm quickconfig -force
}

# 4. Configure firewall rules
Write-Host "[4/6] Enabling firewall rules for WinRM..."
Enable-NetFirewallRule -Name "WINRM-HTTP-In-TCP"
Enable-NetFirewallRule -Name "WINRM-HTTP-In-TCP-PUBLIC" -ErrorAction SilentlyContinue

# 5. Allow remote access for non-domain (optional but common)
Write-Host "[5/6] Configuring TrustedHosts (for workgroup environments)..."
Set-Item WSMan:\localhost\Client\TrustedHosts -Value "*" -Force

# 6. Ensure user access (optional step)
Write-Host "[6/6] Adding current user to Remote Management Users group..."
$currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
Add-LocalGroupMember -Group "Remote Management Users" -Member $currentUser -ErrorAction SilentlyContinue

# Final status
Write-Host "`n=== Configuration Complete ===" -ForegroundColor Green

# Validation checks
Write-Host "`nValidating setup..." -ForegroundColor Cyan
Write-Host "WinRM Service Status:"
Get-Service WinRM

Write-Host "`nWinRM Listener:"
winrm enumerate winrm/config/listener

Write-Host "`nFirewall Rules:"
Get-NetFirewallRule -DisplayGroup "Windows Remote Management"

Write-Host "`nMachine is ready for remote PowerShell access." -ForegroundColor Green