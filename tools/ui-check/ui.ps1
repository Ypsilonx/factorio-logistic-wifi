# Ovládá okno Factoria skutečnou myší a klávesnicí. Kroky jsou příkazy níže, souřadnice jsou dlaždice mapy
# (hráč stojí na 0;5, přiblížení 2). Kurzor nakonec vrátí tam, kde byl.
param([int]$Id, [string]$Out, [string]$Steps)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W { public struct R { public int L,T,Rt,B; } public struct P { public int X,Y; }
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out R r);
[DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref P p);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern bool GetCursorPos(out P p);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
[DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f); }
"@
[void][W]::SetProcessDPIAware(); $z = [UIntPtr]::Zero
$h = (Get-Process -Id $Id).MainWindowHandle
$old = New-Object W+P; [void][W]::GetCursorPos([ref]$old)
[void][W]::SetForegroundWindow($h); Start-Sleep -Milliseconds 400
$r = New-Object W+R; [void][W]::GetClientRect($h, [ref]$r)
$c = New-Object W+P; $c.X = $r.Rt / 2; $c.Y = $r.B / 2; [void][W]::ClientToScreen($h, [ref]$c)

# Klikat a psát jen do vlastního okna; kdyby bylo vpředu jiné, raději skončit
function Guard { if ([W]::GetForegroundWindow() -ne $h) { [void][W]::SetCursorPos($old.X, $old.Y); "okno není vpředu, končím"; exit } }
function Set-Mouse([double]$x, [double]$y) { [void][W]::SetCursorPos($c.X + $x * 64, $c.Y + ($y - 5) * 64); Start-Sleep -Milliseconds 300 }
function Push-Button($flag) { Guard; [W]::mouse_event($flag,0,0,0,$z); Start-Sleep -Milliseconds 120 }
function Invoke-Click([double]$x, [double]$y) { Set-Mouse $x $y; Push-Button 2; Push-Button 4; Start-Sleep -Milliseconds 250 }
function Invoke-Drag([double]$a, [double]$b, [double]$x, [double]$y) { Set-Mouse $a $b; Push-Button 2; Set-Mouse $x $y; Push-Button 4; Start-Sleep -Milliseconds 300 }
# Virtuální kód klávesy a případně držená klávesa (Ctrl = 0x11, Shift = 0x10)
function Send-Key([int]$k, [int]$mod = 0) {
  Guard
  if ($mod) { [W]::keybd_event($mod,0,0,$z); Start-Sleep -Milliseconds 60 }
  [W]::keybd_event($k,0,0,$z); Start-Sleep -Milliseconds 80; [W]::keybd_event($k,0,2,$z)
  if ($mod) { Start-Sleep -Milliseconds 60; [W]::keybd_event($mod,0,2,$z) }
  Start-Sleep -Milliseconds 250
}
function Shot($name) {
  $b = New-Object Drawing.Bitmap $r.Rt, $r.B; $g = [Drawing.Graphics]::FromImage($b); $dc = $g.GetHdc()
  [void][W]::PrintWindow($h, $dc, 3); $g.ReleaseHdc($dc); $b.Save("$Out/$name.png")
}
Invoke-Expression $Steps
[void][W]::SetCursorPos($old.X, $old.Y); "hotovo"
