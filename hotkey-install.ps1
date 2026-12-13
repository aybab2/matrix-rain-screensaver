# Makes Ctrl+M start the Matrix rain at any time, and starts the screen saver after the idle wait. A tiny listener (MatrixRain.exe /hotkey) starts
# now, at every sign-in, and again within 15 minutes if anything closes it. No admin / UAC needed.
$ErrorActionPreference = 'Stop'
$exe = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'MatrixRain.exe'
if (-not (Test-Path $exe)) { throw "MatrixRain.exe not found - run build.ps1 first." }

Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'MatrixRainHotkey' -Value "`"$exe`" /hotkey /startup"

# Keep-alive: every 15 minutes, start the listener again if something closed it (a copy already running exits at once).
$a = New-ScheduledTaskAction -Execute $exe -Argument '/hotkey /startup' -WorkingDirectory (Split-Path -Parent $exe)
$t = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 15)
$s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero)
$pr = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName 'MatrixRain listener keep-alive' -Description 'Every 15 minutes, starts the Matrix Rain screen saver listener if it is not running.' -Action $a -Trigger $t -Settings $s -Principal $pr -Force | Out-Null

$running = Get-CimInstance Win32_Process -Filter "Name='MatrixRain.exe'" | Where-Object { $_.CommandLine -like '*/hotkey*' }
if (-not $running) {
  $p = Start-Process $exe -ArgumentList '/hotkey' -PassThru
  Start-Sleep -Milliseconds 800
  $p.Refresh()
  if ($p.HasExited -and $p.ExitCode -eq 2) { throw 'Ctrl+M is already used by another program - hotkey not set.' }
}
Write-Host 'Ctrl+M now starts the Matrix rain (also after restarts).'
