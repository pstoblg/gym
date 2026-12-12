# Gym Coach: start the bridge automatically when you log in to Windows, hidden (no window).
# Run once:   right-click -> "Run with PowerShell"   (or: powershell -ExecutionPolicy Bypass -File install-autostart.ps1)
# Remove:     powershell -ExecutionPolicy Bypass -File install-autostart.ps1 -Remove
# Log:        coach\bridge.log (next to this file)
param([switch]$Remove)

$ErrorActionPreference = 'Stop'
$name = 'Gym Coach bridge'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$run  = Join-Path $here 'run-bridge.ps1'
$log  = Join-Path $here 'bridge.log'

function Stop-Bridge {
  Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
    Where-Object { $_.CommandLine -like '*bridge.mjs*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

if ($Remove) {
  if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) {
    Stop-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $name -Confirm:$false
  }
  Stop-Bridge
  Write-Host "Removed. The bridge no longer starts with Windows."
  return
}

# Checks first, so a broken setup doesn't fail silently in the background.
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Node.js not found. Install Node 22 or newer from nodejs.org, then run this again.' }
$major = [int]((node -v).TrimStart('v').Split('.')[0])
if ($major -lt 22) { throw "Node $(node -v) is too old, the bridge needs 22 or newer." }
if (-not (Test-Path (Join-Path $here 'config.local.json'))) { throw "Missing coach\config.local.json. See coach\README.md, step 2." }

# run-bridge.ps1 restarts the bridge if it stops; the task just launches it hidden at logon.
$arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$run`""
$action   = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg -WorkingDirectory $here
$trigger  = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
              -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Settings $settings `
  -Description 'Answers the Coach tab of the Gym app with Claude Code (coach/bridge.mjs).' -Force | Out-Null

Stop-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
Stop-Bridge   # an old copy (e.g. a start-coach.cmd window) would compete for the connection
Start-ScheduledTask -TaskName $name
Write-Host "Done. The bridge runs now and starts hidden every time you log in."
Write-Host "Log: $log"
Write-Host "Check in the app: Coach tab should say 'PC online'."
