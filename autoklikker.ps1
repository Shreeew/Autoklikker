# Autoklikker for Minecraft (Windows)
#
# Left-clicks in a fixed pattern: click, pause, click, pause ...
# Made for standing AFK at XP farms.
# Page Up = start / pause, Page Down = quit.
#
# Examples:
#   .\start-autoklikker.bat                      (default: 0.7 s and 20 s)
#   .\start-autoklikker.bat -Pauses 1.5,10       (custom pattern)
#   .\start-autoklikker.bat -Pauses 5            (fixed 5 s pause)
#   .\start-autoklikker.bat -NoBackground        (only click while Minecraft is focused)
#
# Safety: the script uses no network, writes no files, does not need
# administrator rights and only sends clicks to the Minecraft window.

param(
    # Pause in seconds after each click. The list repeats.
    # Default: click, 0.7 s, click, 20 s, click, 0.7 s, click, 20 s ...
    # Use a dot for decimals and separate with commas, e.g. 0.7,20
    [string]$Pauses = "0.7,20",

    # Do not click while Minecraft is not the focused window.
    [switch]$NoBackground
)

$ErrorActionPreference = 'Stop'

# Hotkeys (virtual key codes): PgUp=0x21, PgDn=0x22, F8=0x77, F9=0x78, F10=0x79
$VK_START = 0x21  # Page Up
$VK_QUIT  = 0x22  # Page Down

$MinPause   = 0.1
$StartDelay = 5    # seconds from pressing Page Up to the first click
$inv = [Globalization.CultureInfo]::InvariantCulture

$pauseList = @()
foreach ($part in ($Pauses -split '[,;\s]+' | Where-Object { $_ })) {
    $num = 0.0
    if (-not [double]::TryParse($part, [Globalization.NumberStyles]::Float, $inv, [ref]$num) -or $num -lt $MinPause) {
        throw "Invalid pause '$part'. Use numbers with a dot, at least $MinPause, e.g. -Pauses 0.7,20"
    }
    $pauseList += $num
}
if ($pauseList.Count -eq 0) { throw "Give at least one pause, e.g. -Pauses 0.7,20" }

Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class Clicker {
    [DllImport("user32.dll")] static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    delegate bool EnumProc(IntPtr h, IntPtr p);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr p);
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int Left, Top, Right, Bottom; }

    const uint MOUSEEVENTF_LEFTDOWN = 0x0002, MOUSEEVENTF_LEFTUP = 0x0004;
    const uint WM_LBUTTONDOWN = 0x0201, WM_LBUTTONUP = 0x0202;

    static string Text(IntPtr h, bool className) {
        var sb = new StringBuilder(256);
        if (className) GetClassName(h, sb, 256); else GetWindowText(h, sb, 256);
        return sb.ToString();
    }

    static string ProcessName(IntPtr h) {
        try {
            uint pid; GetWindowThreadProcessId(h, out pid);
            return System.Diagnostics.Process.GetProcessById((int)pid).ProcessName;
        } catch { return ""; }
    }

    // Minecraft Java (also via CurseForge, Prism, Lunar etc.) runs in java.exe/javaw.exe.
    // A window counts if it belongs to a Java process and has a GLFW/LWJGL window class
    // or "Minecraft" in its title. A browser tab about Minecraft will not match.
    static bool IsMinecraft(IntPtr h) {
        if (h == IntPtr.Zero) return false;
        if (!ProcessName(h).StartsWith("java", StringComparison.OrdinalIgnoreCase)) return false;
        string c = Text(h, true);
        string t = Text(h, false);
        return c.StartsWith("GLFW") || c.StartsWith("LWJGL") || t.IndexOf("Minecraft", StringComparison.OrdinalIgnoreCase) >= 0;
    }

    // For troubleshooting: which window is focused right now?
    public static string DescribeFocusedWindow() {
        IntPtr h = GetForegroundWindow();
        return "'" + Text(h, false) + "' (class " + Text(h, true) + ", process " + ProcessName(h) + ")";
    }

    public static bool MinecraftFocused() { return IsMinecraft(GetForegroundWindow()); }

    static IntPtr FindMinecraft() {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr h, IntPtr p) {
            if (IsWindowVisible(h) && IsMinecraft(h)) { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    // Normal click at the mouse cursor (only used while Minecraft is focused).
    public static void LeftClick() {
        mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, UIntPtr.Zero);
        System.Threading.Thread.Sleep(30);
        mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, UIntPtr.Zero);
    }

    // Background click: sends the click straight to the Minecraft window without moving your mouse.
    public static bool BackgroundClick() {
        IntPtr h = FindMinecraft();
        if (h == IntPtr.Zero) return false;
        RECT r; GetClientRect(h, out r);
        int x = (r.Right - r.Left) / 2, y = (r.Bottom - r.Top) / 2;
        IntPtr pos = (IntPtr)((y << 16) | (x & 0xFFFF));
        PostMessage(h, WM_LBUTTONDOWN, (IntPtr)1, pos);
        System.Threading.Thread.Sleep(30);
        PostMessage(h, WM_LBUTTONUP, IntPtr.Zero, pos);
        return true;
    }
}
"@

function IsPressed([int]$vk) { ([Clicker]::GetAsyncKeyState($vk) -band 0x8000) -ne 0 }
function Fmt([double]$n) { $n.ToString($inv) }

$running = $false
$prevStart = $false
$nextClick = Get-Date
$step = 0
$count = 0
$reportedNotFound = $false
$where = ""

Write-Host ""
Write-Host ("Autoklikker ready. Pause after each click: " + (($pauseList | ForEach-Object { (Fmt $_) + " s" }) -join ", ") + " (repeats)") -ForegroundColor Green
Write-Host "  Page Up   = start / pause"
Write-Host "  Page Down = quit (or close this window)"
if ($NoBackground) {
    Write-Host "  Only clicks while Minecraft is the focused window."
} else {
    Write-Host "  Also clicks in Minecraft when you tab out (press F3+P in-game first)."
}
Write-Host ""
Write-Host "Status: PAUSED" -ForegroundColor Yellow

while ($true) {
    if (IsPressed $VK_QUIT) {
        Write-Host "Quitting. $count clicks in total." -ForegroundColor Cyan
        break
    }

    $start = IsPressed $VK_START
    if ($start -and -not $prevStart) {
        $running = -not $running
        if ($running) {
            Write-Host "Status: RUNNING. First click in $StartDelay seconds ..." -ForegroundColor Green
            $step = 0
            $nextClick = (Get-Date).AddSeconds($StartDelay)
            $reportedNotFound = $false
        } else {
            Write-Host "Status: PAUSED ($count clicks so far)" -ForegroundColor Yellow
        }
    }
    $prevStart = $start

    if ($running -and (Get-Date) -ge $nextClick) {
        $clicked = $false
        if ([Clicker]::MinecraftFocused()) {
            [Clicker]::LeftClick()
            $clicked = $true
            $where = "focused"
        } elseif (-not $NoBackground) {
            $clicked = [Clicker]::BackgroundClick()
            $where = "background"
        }
        if ($clicked) {
            $count++
            $pause = $pauseList[$step % $pauseList.Count]
            $step++
            $nextClick = (Get-Date).AddSeconds($pause)
            Write-Host ("  Click #{0} ({1}). Next in {2} s" -f $count, $where, (Fmt $pause))
            $reportedNotFound = $false
        } elseif (-not $reportedNotFound) {
            Write-Host ("  Could not find the Minecraft window. Focused window: " + [Clicker]::DescribeFocusedWindow()) -ForegroundColor Red
            $reportedNotFound = $true
        }
    }
    Start-Sleep -Milliseconds 20
}
