# bootstrap.ps1 — Windows 11 Pro (Dual-Boot PC) lightweight setup
#
# Usage (from Windows Terminal / PowerShell):
#   irm https://raw.githubusercontent.com/azheng8/bootstrap/main/windows/bootstrap.ps1 | iex
#
# What this does:
#   1. Installs core apps via winget (1Password, Chrome, Firefox, Steam, Discord, Git, Terminal, etc.)
#   2. Applies dual-boot + QoL registry tweaks (UTC hardware clock for CachyOS dual-boot, dark mode, file extensions)
#   3. Prints remaining manual items (1Password toggles, Ghostty-on-Windows note)

$ErrorActionPreference = "Stop"

Write-Host "=== Windows 11 Dual-Boot Bootstrap ===" -ForegroundColor Cyan

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Error "winget is not available. Install or update 'App Installer' from the Microsoft Store first."
    exit 1
}

$packages = @(
    "AgileBits.1Password",
    "AgileBits.1Password.CLI",
    "Google.Chrome",
    "Mozilla.Firefox",
    "Valve.Steam",
    "Discord.Discord",
    "Git.Git",
    "Microsoft.WindowsTerminal",
    "Obsidian.Obsidian",
    "VideoLAN.VLC"
)

Write-Host "`n[..] Installing apps via winget..." -ForegroundColor Yellow
foreach ($pkg in $packages) {
    Write-Host "  -> $pkg"
    winget install --id $pkg --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) {
        # -1978335189 (0x8A15002B) = already installed / no applicable upgrade
        Write-Warning "winget exited with code $LASTEXITCODE for $pkg (continuing...)"
    }
}

Write-Host "`n[..] Applying user-level Explorer & theme tweaks..." -ForegroundColor Yellow
$explorerAdv = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
Set-ItemProperty -Path $explorerAdv -Name "HideFileExt" -Value 0 -Type DWord
Set-ItemProperty -Path $explorerAdv -Name "Hidden" -Value 1 -Type DWord

$personalize = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
if (Test-Path $personalize) {
    Set-ItemProperty -Path $personalize -Name "AppsUseLightTheme" -Value 0 -Type DWord
    Set-ItemProperty -Path $personalize -Name "SystemUsesLightTheme" -Value 0 -Type DWord
}

$searchReg = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"
if (Test-Path $searchReg) {
    Set-ItemProperty -Path $searchReg -Name "BingSearchEnabled" -Value 0 -Type DWord
}

# Dual-boot UTC hardware clock (prevents Windows & CachyOS clock drift)
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$tzKey = "HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation"
if ($isAdmin) {
    Write-Host "[..] Setting RealTimeIsUniversal=1 for CachyOS dual-boot clock sync..." -ForegroundColor Yellow
    Set-ItemProperty -Path $tzKey -Name "RealTimeIsUniversal" -Value 1 -Type DWord
} else {
    Write-Host "`n[warn] Not running as Administrator — skipped RealTimeIsUniversal=1 (dual-boot UTC clock)." -ForegroundColor DarkYellow
    Write-Host "       Run once in an elevated PowerShell:"
    Write-Host "       reg add `"HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation`" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f"
}

Write-Host "`n================================================" -ForegroundColor Green
Write-Host "  Windows Bootstrap Complete!" -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  Note on Ghostty:"
Write-Host "    Upstream Ghostty does not ship an official Windows build yet."
Write-Host "    Windows Terminal was installed; if you want a Ghostty-core Windows port,"
Write-Host "    check out 'noctty' (winget install AmanThanvi.winghostty)."
Write-Host ""
Write-Host "  Manual steps remaining:"
Write-Host "    1. Open 1Password -> Sign in -> Settings -> Developer -> enable CLI & SSH agent"
Write-Host "    2. Install NVIDIA / MSI X870E / Razer drivers if needed"
Write-Host ""
