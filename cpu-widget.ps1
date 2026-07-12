#requires -Version 7
param([switch]$Foreground)

$ErrorActionPreference = 'Stop'
$cfgPath = Join-Path $env:USERPROFILE '.cpu-load-widget-pos.json'
$created = $false
$mutex = [Threading.Mutex]::new($true, 'Global\CpuLoadWidgetSingleton', [ref]$created)
if (-not $created) { exit }

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
. (Join-Path $PSScriptRoot 'widget-common.ps1')

$win = New-MonitorWindow -Title 'CPU load' -Width 850 -Height 152 -Left 32 -Top 32 -CfgPath $cfgPath
$root = [Windows.Controls.Grid]::new()
$root.Margin = '13,10,13,10'
$win.Content = $root
$canvas = [Windows.Controls.Canvas]::new()
$root.Children.Add($canvas) | Out-Null

$cpu = [Diagnostics.PerformanceCounter]::new('Processor', '% Processor Time', '_Total')
$cores = @()
try {
  $cores = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor | Where-Object Name -ne '_Total' | Sort-Object { [int]$_.Name }).Name
} catch { $cores = 0..([Environment]::ProcessorCount - 1) | ForEach-Object { "$_" } }
$coreCounters = @($cores | ForEach-Object { [Diagnostics.PerformanceCounter]::new('Processor', '% Processor Time', "$_") })
[void]$cpu.NextValue(); foreach ($c in $coreCounters) { [void]$c.NextValue() }
$boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime

function Draw-Cpu {
  $canvas.Children.Clear()
  $w = [math]::Max(780, $root.ActualWidth)
  $count = $coreCounters.Count
  $columns = if ($count -le 8) { 2 } elseif ($count -le 16) { 4 } else { 4 }
  $rows = [math]::Ceiling($count / $columns)
  $cellW = ($w - 8) / $columns
  $rowH = [math]::Min(22, 70 / [math]::Max(1, $rows))
  for ($i=0; $i -lt $count; $i++) {
    $col = [math]::Floor($i / $rows); $row = $i % $rows
    $x = $col * $cellW; $y = $row * $rowH
    try { $v = [math]::Min(100, [math]::Max(0, $coreCounters[$i].NextValue())) } catch { $v = 0 }
    Add-Text $canvas ("{0,2}[" -f ($i+1)) $x $y '#AEB4B7' 12 | Out-Null
    $barX = $x + 28; $barW = $cellW - 78
    Add-Bar $canvas $barX ($y+4) $barW 9 $v '#56D364' '#252A2D'
    Add-Text $canvas ']' ($barX+$barW) $y '#AEB4B7' 12 | Out-Null
    Add-Text $canvas ("{0,5:N1}%" -f $v) ($x+$cellW-51) $y '#C8CCCE' 12 | Out-Null
  }
  $infoY = [math]::Max(78, $rows*$rowH+5)
  $os = Get-CimInstance Win32_OperatingSystem
  $used = ($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)/1MB; $total=$os.TotalVisibleMemorySize/1MB
  Add-Text $canvas 'Mem[' 0 $infoY '#AEB4B7' 12 | Out-Null
  Add-Bar $canvas 34 ($infoY+4) 205 9 (($used/$total)*100) '#56D364' '#252A2D'
  Add-Text $canvas ']' 239 $infoY '#AEB4B7' 12 | Out-Null
  Add-Text $canvas ("{0:N1}G/{1:N1}G" -f $used,$total) 253 $infoY '#C8CCCE' 12 | Out-Null
  $totalCpu = try { $cpu.NextValue() } catch { 0 }
  Add-Text $canvas ("CPU {0:N1}%" -f $totalCpu) 390 $infoY '#4DB6D6' 12 | Out-Null
  Add-Text $canvas ("Processes: {0}" -f (Get-Process).Count) 500 $infoY '#AEB4B7' 12 | Out-Null
  $uptime = (Get-Date)-$boot
  Add-Text $canvas ("Uptime: {0:00}:{1:00}:{2:00}" -f [math]::Floor($uptime.TotalHours),$uptime.Minutes,$uptime.Seconds) 650 $infoY '#4DB6D6' 12 | Out-Null
  Add-Text $canvas 'live · drag to move · right-click to close' 0 ($infoY+25) '#697176' 9 | Out-Null
}

$timer = [Windows.Threading.DispatcherTimer]::new(); $timer.Interval=[TimeSpan]::FromSeconds(1)
$timer.Add_Tick({ Draw-Cpu }); $win.Add_ContentRendered({ Draw-Cpu; $timer.Start() })
$win.Add_Closed({ $timer.Stop(); $cpu.Dispose(); foreach($c in $coreCounters){$c.Dispose()} })
[void]$win.ShowDialog()

