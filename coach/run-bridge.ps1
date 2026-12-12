# Runs the Gym Coach bridge in a loop (restarts it if it stops) and logs to coach\bridge.log.
# Started hidden at logon by the task that install-autostart.ps1 creates. For a visible window use start-coach.cmd.
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$log  = Join-Path $here 'bridge.log'
Set-Location $here
while ($true) {
  if ((Test-Path $log) -and (Get-Item $log).Length -gt 5MB) { Move-Item $log "$log.old" -Force }
  "[$(Get-Date -Format s)] starting bridge" | Out-File $log -Append -Encoding utf8
  & node bridge.mjs 2>&1 | ForEach-Object { "$_" } | Out-File $log -Append -Encoding utf8
  "[$(Get-Date -Format s)] bridge stopped (exit $LASTEXITCODE), restarting in 10 s" | Out-File $log -Append -Encoding utf8
  Start-Sleep -Seconds 10
}
