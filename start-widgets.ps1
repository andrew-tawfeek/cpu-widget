#requires -Version 7
$pwsh=(Get-Command pwsh).Source
Start-Process $pwsh -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'cpu-widget.ps1')
Start-Process $pwsh -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'gpu-widget.ps1')

