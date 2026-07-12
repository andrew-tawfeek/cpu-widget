function Brush([string]$color) { [Windows.Media.BrushConverter]::new().ConvertFromString($color) }
function Add-Text($canvas,[string]$text,[double]$x,[double]$y,[string]$color,[double]$size) {
  $t=[Windows.Controls.TextBlock]::new();$t.Text=$text;$t.Foreground=Brush $color;$t.FontFamily='Cascadia Mono, Consolas';$t.FontSize=$size
  [Windows.Controls.Canvas]::SetLeft($t,$x);[Windows.Controls.Canvas]::SetTop($t,$y);$canvas.Children.Add($t)|Out-Null;$t
}
function Add-Bar($canvas,[double]$x,[double]$y,[double]$w,[double]$h,[double]$pct,[string]$fill,[string]$back) {
  $bg=[Windows.Shapes.Rectangle]::new();$bg.Width=$w;$bg.Height=$h;$bg.Fill=Brush $back;[Windows.Controls.Canvas]::SetLeft($bg,$x);[Windows.Controls.Canvas]::SetTop($bg,$y);$canvas.Children.Add($bg)|Out-Null
  $fg=[Windows.Shapes.Rectangle]::new();$fg.Width=$w*[math]::Min(100,[math]::Max(0,$pct))/100;$fg.Height=$h;$fg.Fill=Brush $fill;[Windows.Controls.Canvas]::SetLeft($fg,$x);[Windows.Controls.Canvas]::SetTop($fg,$y);$canvas.Children.Add($fg)|Out-Null
}
function New-MonitorWindow([string]$Title,[double]$Width,[double]$Height,[double]$Left,[double]$Top,[string]$CfgPath) {
  if (-not ('HardwareDesktopHost' -as [type])) {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class HardwareDesktopHost {
  public delegate bool EnumProc(IntPtr hwnd, IntPtr param);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindow(string c, string n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string n);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr h,uint m,IntPtr w,IntPtr l,uint f,uint t,out IntPtr r);
  [DllImport("user32.dll")] static extern IntPtr SetParent(IntPtr c,IntPtr p);
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X,Y; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h,out RECT r);
  [DllImport("user32.dll")] static extern IntPtr GetParent(IntPtr h);
  [DllImport("user32.dll")] static extern bool ScreenToClient(IntPtr h,ref POINT p);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h,IntPtr a,int x,int y,int cx,int cy,uint f);
  static POINT dragCursor, dragOrigin;
  public static bool Attach(IntPtr child) {
    IntPtr progman=FindWindow("Progman",null), result;
    if(progman!=IntPtr.Zero) SendMessageTimeout(progman,0x052C,IntPtr.Zero,IntPtr.Zero,0,1000,out result);
    IntPtr host=IntPtr.Zero;
    EnumWindows(delegate(IntPtr top,IntPtr p){IntPtr view=FindWindowEx(top,IntPtr.Zero,"SHELLDLL_DefView",null);if(view!=IntPtr.Zero){host=view;return false;}return true;},IntPtr.Zero);
    if(host==IntPtr.Zero) host=progman;
    return child!=IntPtr.Zero && host!=IntPtr.Zero && SetParent(child,host)!=IntPtr.Zero;
  }
  public static void StartDrag(IntPtr child) {
    GetCursorPos(out dragCursor); RECT r; GetWindowRect(child,out r);
    dragOrigin=new POINT { X=r.L, Y=r.T }; IntPtr parent=GetParent(child);
    if(parent!=IntPtr.Zero) ScreenToClient(parent,ref dragOrigin);
  }
  public static void Drag(IntPtr child) {
    POINT now; GetCursorPos(out now);
    SetWindowPos(child,IntPtr.Zero,dragOrigin.X+now.X-dragCursor.X,dragOrigin.Y+now.Y-dragCursor.Y,0,0,0x0001|0x0004);
  }
  public static POINT Position(IntPtr child) {
    RECT r; GetWindowRect(child,out r); POINT p=new POINT { X=r.L,Y=r.T };
    IntPtr parent=GetParent(child); if(parent!=IntPtr.Zero) ScreenToClient(parent,ref p); return p;
  }
  public static void Position(IntPtr child,int x,int y) {
    SetWindowPos(child,IntPtr.Zero,x,y,0,0,0x0001|0x0004);
  }
}
'@
  }
  $w=[Windows.Window]::new();$w.Title=$Title;$w.Width=$Width;$w.Height=$Height;$w.Left=$Left;$w.Top=$Top;$w.WindowStyle='None';$w.AllowsTransparency=$true;$w.Background=Brush '#F21A1D1F';$w.ResizeMode='NoResize';$w.ShowInTaskbar=$false;$w.Topmost=$false
  $savedX=$null;$savedY=$null
  if(Test-Path $CfgPath){try{$p=Get-Content $CfgPath -Raw|ConvertFrom-Json;if($null-ne $p.Left){$w.Left=[double]$p.Left;$w.Top=[double]$p.Top}}catch{}}
  if(Test-Path $CfgPath){try{$p=Get-Content $CfgPath -Raw|ConvertFrom-Json;if($null-ne $p.X){$savedX=[int]$p.X;$savedY=[int]$p.Y}}catch{}}
  $w.Tag=@{ CfgPath=$CfgPath; X=$savedX; Y=$savedY; Dragging=$false }
  $w.Add_PreviewMouseLeftButtonDown({
    param($sender,$e)
    $handle=[Windows.Interop.WindowInteropHelper]::new($sender).Handle
    [HardwareDesktopHost]::StartDrag($handle);$sender.Tag.Dragging=$true;[void]$sender.CaptureMouse()
    $e.Handled=$true
  })
  $w.Add_PreviewMouseMove({param($sender,$e);if($sender.Tag.Dragging -and $e.LeftButton -eq [Windows.Input.MouseButtonState]::Pressed){$handle=[Windows.Interop.WindowInteropHelper]::new($sender).Handle;[HardwareDesktopHost]::Drag($handle);$e.Handled=$true}})
  $w.Add_PreviewMouseLeftButtonUp({param($sender,$e);if($sender.Tag.Dragging){$sender.Tag.Dragging=$false;$sender.ReleaseMouseCapture();$handle=[Windows.Interop.WindowInteropHelper]::new($sender).Handle;$p=[HardwareDesktopHost]::Position($handle);@{X=$p.X;Y=$p.Y}|ConvertTo-Json|Set-Content $sender.Tag.CfgPath -Encoding utf8;$e.Handled=$true}})
  $w.Add_LostMouseCapture({param($sender,$e);$sender.Tag.Dragging=$false})
  $w.Add_PreviewMouseRightButtonDown({param($sender,$e);$e.Handled=$true;$sender.Close()})
  $w.Add_SourceInitialized({param($sender,$e);try{$handle=[Windows.Interop.WindowInteropHelper]::new($sender).Handle;[void][HardwareDesktopHost]::Attach($handle);if($null-ne $sender.Tag.X){[HardwareDesktopHost]::Position($handle,$sender.Tag.X,$sender.Tag.Y)}}catch{}})
  $w
}
