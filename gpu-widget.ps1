#requires -Version 7
param([switch]$Foreground)

$ErrorActionPreference = 'Stop'
$cfgPath = Join-Path $env:USERPROFILE '.gpu-load-widget-pos.json'
$created = $false
$mutex = [Threading.Mutex]::new($true, 'Global\GpuLoadWidgetSingleton', [ref]$created)
if (-not $created) { exit }
if (-not (Get-Command nvidia-smi -ErrorAction SilentlyContinue)) { throw 'nvidia-smi was not found. Install/update the NVIDIA driver.' }

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
. (Join-Path $PSScriptRoot 'widget-common.ps1')
$win = New-MonitorWindow -Title 'GPU load' -Width 850 -Height 330 -Left 32 -Top 205 -CfgPath $cfgPath
$root=[Windows.Controls.Grid]::new(); $root.Margin='13,9,13,10'; $win.Content=$root
$canvas=[Windows.Controls.Canvas]::new(); $root.Children.Add($canvas)|Out-Null
$gpuHistory = [Collections.Generic.Queue[double]]::new()
$memHistory = [Collections.Generic.Queue[double]]::new()

function Get-GpuStats {
  $fields='name,utilization.gpu,utilization.memory,memory.used,memory.total,temperature.gpu,clocks.current.graphics,clocks.current.memory,power.draw,power.limit,pcie.link.gen.current,pcie.link.width.current'
  $line = & nvidia-smi "--query-gpu=$fields" '--format=csv,noheader,nounits' 2>$null | Select-Object -First 1
  if (-not $line) { throw 'No NVIDIA GPU data returned' }
  $p=@($line -split ',\s*'); @{name=$p[0]; gpu=[double]$p[1]; memUtil=[double]$p[2]; memUsed=[double]$p[3]; memTotal=[double]$p[4]; temp=[double]$p[5]; core=[double]$p[6]; memClock=[double]$p[7]; watts=[double]$p[8]; wattLimit=[double]$p[9]; gen=$p[10]; width=$p[11]}
}

function Draw-Gpu {
  try { $s=Get-GpuStats } catch {
    $canvas.Children.Clear(); Add-Text $canvas $_.Exception.Message 0 5 '#E66A6A' 12 | Out-Null; return
  }
  $gpuHistory.Enqueue($s.gpu); $memHistory.Enqueue($s.memUtil)
  while($gpuHistory.Count -gt 60){[void]$gpuHistory.Dequeue()}; while($memHistory.Count -gt 60){[void]$memHistory.Dequeue()}
  $canvas.Children.Clear(); $w=[math]::Max(780,$root.ActualWidth)
  Add-Text $canvas ("Device 0  {0}" -f $s.name) 0 0 '#4DB6D6' 12 | Out-Null
  Add-Text $canvas ("PCIe GEN {0}@16x  PWR {1:N0}/{2:N0}W" -f $s.gen,$s.watts,$s.wattLimit) 310 0 '#AEB4B7' 12 | Out-Null
  Add-Text $canvas ("GPU {0:N0}MHz   MEM {1:N0}MHz   TEMP " -f $s.core,$s.memClock) 0 21 '#4DB6D6' 12 | Out-Null
  $tempColor = if($s.temp -ge 80){'#E66A6A'}else{'#56D364'}
  Add-Text $canvas ("{0:N0}°C" -f $s.temp) 270 21 $tempColor 12 | Out-Null
  Add-Text $canvas 'GPU[' 0 43 '#4DB6D6' 12 | Out-Null; Add-Bar $canvas 34 47 220 9 $s.gpu '#56D364' '#252A2D'; Add-Text $canvas ('] {0,3:N0}%' -f $s.gpu) 254 43 '#C8CCCE' 12|Out-Null
  Add-Text $canvas 'MEM[' 335 43 '#4DB6D6' 12 | Out-Null; Add-Bar $canvas 369 47 220 9 (($s.memUsed/$s.memTotal)*100) '#56D364' '#252A2D'; Add-Text $canvas ('] {0:N0}/{1:N0} MiB' -f $s.memUsed,$s.memTotal) 589 43 '#C8CCCE' 12|Out-Null
  $gx=0;$gy=74;$gw=$w-2;$gh=200
  $border=[Windows.Shapes.Rectangle]::new();$border.Width=$gw;$border.Height=$gh;$border.Stroke=Brush '#70777A';$border.StrokeThickness=1;[Windows.Controls.Canvas]::SetLeft($border,$gx);[Windows.Controls.Canvas]::SetTop($border,$gy);$canvas.Children.Add($border)|Out-Null
  foreach($pct in 25,50,75){$yy=$gy+$gh-($pct/100*$gh);$l=[Windows.Shapes.Line]::new();$l.X1=$gx;$l.X2=$gx+$gw;$l.Y1=$yy;$l.Y2=$yy;$l.Stroke=Brush '#262C2F';$l.StrokeThickness=1;$canvas.Children.Add($l)|Out-Null;Add-Text $canvas "$pct" 3 ($yy-14) '#697176' 9|Out-Null}
  Add-Text $canvas 'GPU %' 5 ($gy+5) '#4DB6D6' 11|Out-Null; Add-Text $canvas 'GPU mem%' 5 ($gy+22) '#56D364' 11|Out-Null
  $idx=0; foreach($series in @(@($gpuHistory),@($memHistory))){$poly=[Windows.Shapes.Polyline]::new();$seriesColor=if($idx-eq 0){'#4DB6D6'}else{'#56D364'};$poly.Stroke=Brush $seriesColor;$poly.StrokeThickness=1;$vals=$series; for($i=0;$i-lt $vals.Count;$i++){ $x=$gx+$gw-(($vals.Count-1-$i)*($gw/59));$y=$gy+$gh-($vals[$i]/100*$gh);$poly.Points.Add([Windows.Point]::new($x,$y))};$canvas.Children.Add($poly)|Out-Null;$idx++}
  Add-Text $canvas '60s' 1 ($gy+$gh+2) '#697176' 9|Out-Null; Add-Text $canvas '0s' ($gw-18) ($gy+$gh+2) '#697176' 9|Out-Null
}
$timer=[Windows.Threading.DispatcherTimer]::new();$timer.Interval=[TimeSpan]::FromSeconds(1)
$timer.Add_Tick({Draw-Gpu});$win.Add_ContentRendered({Draw-Gpu;$timer.Start()});$win.Add_Closed({$timer.Stop()});[void]$win.ShowDialog()
