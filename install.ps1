<#
  Brave Auto-Setup
  ----------------
  Installiert Brave, setzt Richtlinien, laedt Erweiterungen und legt
  Google als Start- und Neuer-Tab-Seite fest.

  Aufruf (PowerShell als Administrator):
    irm https://raw.githubusercontent.com/Netpunk-Git/brave-setup/main/install.ps1 | iex

  Oder aus einem lokalen Klon:
    .\install.ps1
    .\install.ps1 -ResetProfile     # bestehendes Profil sichern und frisch starten

  Hinweis: Diese Datei bleibt bewusst ASCII (keine Umlaute), damit
  Windows PowerShell 5.1 sie fehlerfrei liest.
#>
param(
    [string]$Repo   = 'Netpunk-Git/brave-setup',
    [string]$Branch = 'main',
    [switch]$ResetProfile
)

$ErrorActionPreference = 'Stop'
$Version = '1.4.0'

function Say ($m) { Write-Host "  > $m" -ForegroundColor Green }
function Warn($m) { Write-Host "  ! $m" -ForegroundColor Yellow }
function Step($m) { Write-Host ""; Write-Host "  [ $m ]" -ForegroundColor Green }

# ---------------------------------------------------------------------
# Einstellungen
# ---------------------------------------------------------------------
$StartUrl = 'https://www.google.com'

# Erweiterungen aus dem Chrome Web Store (werden erzwungen installiert)
$StoreExtensions = [ordered]@{
    '1Password'        = 'aeblfdkhhhdcdjpifhhbdiojplfjncoa'
    'BetterTTV'        = 'ajopnjidmegmdimjlfnijceegpefgped'
    'AdGuard AdBlocker'= 'bgnkhhnnamicmpeenaelnjfhikgbkllg'
    'AdGuard Extra'    = 'gkeojjjcdcopjkbelgbcpckplegclfeg'
}

# Richtlinien (DWORD) - funktionieren auch auf privaten PCs ohne Domaene
$Policies = [ordered]@{
    'BraveRewardsDisabled'      = 1   # Rewards / BAT aus
    'BraveWalletDisabled'       = 1   # Krypto-Wallet aus
    'BraveVPNDisabled'          = 1   # VPN-Werbung aus
    'BraveAIChatEnabled'        = 0   # Leo KI aus
    'BraveNewsDisabled'         = 1   # Brave News aus
    'BraveTalkDisabled'         = 1   # Brave Talk aus
    'BraveP3AEnabled'           = 0   # Telemetrie aus
    'BraveStatsPingEnabled'     = 0   # Nutzungs-Ping aus
    'MetricsReportingEnabled'   = 0   # Absturz-/Nutzungsdaten aus
    'PasswordManagerEnabled'    = 0   # Passwoerter macht 1Password
    'AutofillCreditCardEnabled' = 0   # Kreditkarten macht 1Password
}

# ---------------------------------------------------------------------
Write-Host ""
Write-Host "  BRAVE SETUP v$Version" -ForegroundColor Green
Write-Host "  ---------------------" -ForegroundColor Green

# --- 0. Adminrechte ---------------------------------------------------
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "  Bitte PowerShell als Administrator starten." -ForegroundColor Red
    return
}

# --- 1. Quelldateien finden oder von GitHub laden ---------------------
Step 'Dateien'
$Src = $null
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'config\initial_preferences'))) {
    $Src = $PSScriptRoot
    Say "Nutze lokale Dateien aus $Src"
} else {
    $tmp = Join-Path $env:TEMP "brave-setup-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Path $tmp | Out-Null
    $zip = Join-Path $tmp 'repo.zip'
    $url = "https://github.com/$Repo/archive/refs/heads/$Branch.zip"
    Say "Lade $url"
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
    Expand-Archive -Path $zip -DestinationPath $tmp -Force
    $Src = (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName
}

# Erweiterungen dauerhaft ablegen (entpackte Erweiterungen muessen liegen bleiben)
$Home2 = Join-Path $env:LOCALAPPDATA 'BraveSetup'
New-Item -ItemType Directory -Path $Home2 -Force | Out-Null
Copy-Item -Path (Join-Path $Src 'extensions') -Destination $Home2 -Recurse -Force
# Kopien des Themes (theme-terminal-2 usw.) mit aktualisieren. Die entstehen,
# wenn Brave das Theme nach einer Farbauswahl nicht mehr aus dem alten Ordner annimmt.
Get-ChildItem (Join-Path $Home2 'extensions') -Directory -Filter 'theme-terminal-*' -ErrorAction SilentlyContinue |
    ForEach-Object { Copy-Item (Join-Path $Home2 'extensions\theme-terminal\*') $_.FullName -Recurse -Force }
Say "Theme und Neuer-Tab-Erweiterung liegen in $Home2\extensions"

# --- 2. Profil vorbereiten --------------------------------------------
$UserData   = Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\User Data'
$hadProfile = Test-Path (Join-Path $UserData 'Default')

if ($ResetProfile -and $hadProfile) {
    Step 'Profil zuruecksetzen'
    Get-Process brave -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2
    $backup = "$UserData.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Rename-Item -Path $UserData -NewName (Split-Path $backup -Leaf)
    Say "Altes Profil gesichert: $backup"
    $hadProfile = $false
}

# --- 3. Brave installieren --------------------------------------------
Step 'Installation'
winget install --id Brave.Brave -e --scope machine --silent --accept-package-agreements --accept-source-agreements
if ($LASTEXITCODE -ne 0) {
    Warn "winget Code $LASTEXITCODE (meist: schon installiert oder nur Benutzer-Installation moeglich)."
    winget upgrade --id Brave.Brave -e --silent --accept-package-agreements --accept-source-agreements | Out-Null
}

# Falls der Installer Brave schon gestartet hat: schliessen und das
# gerade erst angelegte (leere) Profil verwerfen, damit die Startwerte greifen.
Start-Sleep -Seconds 3
Get-Process brave -ErrorAction SilentlyContinue | Stop-Process -Force
if (-not $hadProfile -and (Test-Path $UserData)) {
    Start-Sleep -Seconds 2
    Remove-Item -Path $UserData -Recurse -Force
    Say "Vom Installer angelegtes leeres Profil entfernt."
}

# --- 4. Startseite / Startwerte (initial_preferences) -----------------
Step 'Startseite'
$appDirs = @(
    "$env:ProgramFiles\BraveSoftware\Brave-Browser\Application",
    "${env:ProgramFiles(x86)}\BraveSoftware\Brave-Browser\Application",
    "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\Application"
) | Where-Object { $_ -and (Test-Path (Join-Path $_ 'brave.exe')) }

if (-not $appDirs) { throw "brave.exe nicht gefunden - Installation pruefen." }
foreach ($d in $appDirs) {
    Copy-Item -Path (Join-Path $Src 'config\initial_preferences') -Destination (Join-Path $d 'initial_preferences') -Force
    Say "initial_preferences -> $d"
}
if ($hadProfile) {
    Warn "Es gibt schon ein Brave-Profil. Startwerte greifen nur bei einem frischen Profil."
    Warn "Entweder mit -ResetProfile neu ausfuehren oder unter brave://settings/getStarted"
    Warn "'Bestimmte Seite oeffnen' = $StartUrl setzen."
}

# --- 5. Richtlinien ----------------------------------------------------
Step 'Richtlinien'
$key = 'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave'
New-Item -Path $key -Force | Out-Null
foreach ($n in $Policies.Keys) {
    New-ItemProperty -Path $key -Name $n -Value $Policies[$n] -PropertyType DWord -Force | Out-Null
}
Say "Rewards, Wallet, VPN, Leo, News, Talk, Telemetrie, Passwortspeicher: aus"

# Erzwungene Erweiterungen - Liste wird jedes Mal komplett neu geschrieben
$ext = "$key\ExtensionInstallForcelist"
if (Test-Path $ext) { Remove-Item -Path $ext -Recurse -Force }
New-Item -Path $ext -Force | Out-Null
$i = 1
foreach ($name in $StoreExtensions.Keys) {
    $val = "$($StoreExtensions[$name]);https://clients2.google.com/service/update2/crx"
    New-ItemProperty -Path $ext -Name "$i" -Value $val -PropertyType String -Force | Out-Null
    Say "Erweiterung: $name"
    $i++
}

# --- 6. Fertig ---------------------------------------------------------
Step 'Fertig'
Write-Host "  Einmalig von Hand (Reihenfolge einhalten, erst Sync, dann Theme):" -ForegroundColor Green
Write-Host "   1. Sync: brave://settings/braveSync/setup" -ForegroundColor Green
Write-Host "        Erstes Geraet: 'Neue Sync-Kette starten', Code in 1Password speichern" -ForegroundColor Green
Write-Host "        Weitere Geraete: 'Ich habe einen Sync-Code'" -ForegroundColor Green
Write-Host "   2. brave://extensions -> 'Entwicklermodus' an" -ForegroundColor Green
Write-Host "   3. 'Entpackte Erweiterung laden' und nacheinander waehlen:" -ForegroundColor Green
Write-Host "        $Home2\extensions\theme-terminal" -ForegroundColor Green
Write-Host "        $Home2\extensions\google-newtab" -ForegroundColor Green
Write-Host "   4. brave://settings/appearance -> 'Abgerundete Ecken' an" -ForegroundColor Green
Write-Host ""
Write-Host "  Kontrolle: brave://policy" -ForegroundColor Green
Write-Host ""
Set-Clipboard -Value "$Home2\extensions"
