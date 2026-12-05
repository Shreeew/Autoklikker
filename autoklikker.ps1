# Autoklikker for Minecraft (Windows)
#
# Clicks in rounds: N clicks in a row with a short pause between them,
# then a longer wait before the next round. Made for standing AFK at XP farms.
# Page Up = start / pause, Page Down = stop (both can be changed in the window).
#
# Safety: no network and no administrator rights. The only file it touches is its own
# settings file (autoklikker-settings.json) next to this script.
# Clicks are only sent to the Minecraft window.

$ErrorActionPreference = 'Stop'

try {

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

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

    // Minecraft Java (any launcher) runs in java.exe/javaw.exe and uses a GLFW/LWJGL window.
    static bool IsMinecraft(IntPtr h) {
        if (h == IntPtr.Zero) return false;
        string c = Text(h, true);
        string t = Text(h, false);
        bool looksRight = c.StartsWith("GLFW") || c.StartsWith("LWJGL") || t.IndexOf("Minecraft", StringComparison.OrdinalIgnoreCase) >= 0;
        if (!looksRight) return false;
        return ProcessName(h).StartsWith("java", StringComparison.OrdinalIgnoreCase);
    }

    public static bool MinecraftFocused() { return IsMinecraft(GetForegroundWindow()); }

    public static bool MinecraftRunning() { return FindMinecraft() != IntPtr.Zero; }

    static IntPtr FindMinecraft() {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr h, IntPtr p) {
            if (IsWindowVisible(h) && IsMinecraft(h)) { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static void LeftClick() {
        mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, UIntPtr.Zero);
        System.Threading.Thread.Sleep(30);
        mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, UIntPtr.Zero);
    }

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

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Autoklikker" Width="400" SizeToContent="Height" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" Background="#1E1F22"
        FontFamily="Segoe UI" FontSize="14" Foreground="#E6E6E6">
  <Window.Resources>
    <SolidColorBrush x:Key="Card" Color="#2B2D31"/>
    <SolidColorBrush x:Key="Muted" Color="#9A9CA3"/>
    <SolidColorBrush x:Key="Line" Color="#3F4147"/>

    <Style TargetType="TextBox">
      <Setter Property="Background" Value="#1E1F22"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="CaretBrush" Value="#FFFFFF"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="HorizontalContentAlignment" Value="Center"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Width" Value="70"/>
      <Setter Property="Height" Value="34"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="6">
              <ScrollViewer x:Name="PART_ContentHost" Margin="4,0"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="#3BA55D"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="b" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="Background" Value="#3F4147"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="6">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Opacity" Value="0.85"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="b" Property="Opacity" Value="0.35"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#E6E6E6"/>
      <Setter Property="Margin" Value="0,6,0,0"/>
      <Setter Property="Cursor" Value="Hand"/>
    </Style>
  </Window.Resources>

  <StackPanel Margin="20,18,20,20">
    <TextBlock Text="Autoklikker" FontSize="24" FontWeight="Bold" Foreground="#FFFFFF"/>
    <TextBlock Text="AFK clicker for Minecraft XP farms" Foreground="{StaticResource Muted}" Margin="0,2,0,14"/>

    <!-- Status -->
    <Border Background="{StaticResource Card}" CornerRadius="10" Padding="16,14">
      <StackPanel>
        <Grid>
          <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
            <Ellipse x:Name="StatusDot" Width="12" Height="12" Fill="#F0B232" VerticalAlignment="Center"/>
            <TextBlock x:Name="StatusText" Text="Paused" FontSize="18" FontWeight="SemiBold" Margin="10,0,0,0" Foreground="#FFFFFF"/>
          </StackPanel>
          <TextBlock x:Name="CountText" Text="0 clicks" HorizontalAlignment="Right" VerticalAlignment="Center" Foreground="{StaticResource Muted}"/>
        </Grid>
        <TextBlock x:Name="NextText" Text="Press Start or Page Up" FontSize="15" Margin="0,10,0,0"/>
        <TextBlock x:Name="McText" Text="Looking for Minecraft ..." Foreground="{StaticResource Muted}" FontSize="12" Margin="0,4,0,0"/>
      </StackPanel>
    </Border>

    <!-- Settings -->
    <Border Background="{StaticResource Card}" CornerRadius="10" Padding="16,14" Margin="0,12,0,0">
      <StackPanel>
        <TextBlock Text="CLICK PATTERN" FontSize="11" FontWeight="SemiBold" Foreground="{StaticResource Muted}" Margin="0,0,0,8"/>

        <Grid Margin="0,4">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <TextBlock Text="Clicks in a row" VerticalAlignment="Center"/>
          <StackPanel Grid.Column="1" Orientation="Horizontal">
            <Button x:Name="MinusBtn" Content="-" Style="{StaticResource Btn}" Width="34" Height="34" FontSize="18"/>
            <TextBox x:Name="CountBox" Text="2" Width="50" Margin="6,0"/>
            <Button x:Name="PlusBtn" Content="+" Style="{StaticResource Btn}" Width="34" Height="34" FontSize="18"/>
          </StackPanel>
        </Grid>

        <Grid Margin="0,8,0,4">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition Width="22"/>
          </Grid.ColumnDefinitions>
          <TextBlock x:Name="ShortLabel" Text="Time between clicks in a row" VerticalAlignment="Center"/>
          <TextBox x:Name="ShortBox" Grid.Column="1" Text="0.7"/>
          <TextBlock Grid.Column="2" Text="s" VerticalAlignment="Center" Margin="8,0,0,0" Foreground="{StaticResource Muted}"/>
        </Grid>

        <Grid Margin="0,8,0,4">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition Width="22"/>
          </Grid.ColumnDefinitions>
          <TextBlock Text="Wait between rounds" VerticalAlignment="Center"/>
          <TextBox x:Name="LongBox" Grid.Column="1" Text="20"/>
          <TextBlock Grid.Column="2" Text="s" VerticalAlignment="Center" Margin="8,0,0,0" Foreground="{StaticResource Muted}"/>
        </Grid>

        <TextBlock x:Name="PatternText" Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,10,0,0"/>
        <TextBlock x:Name="ErrorText" Foreground="#F23F43" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0" Visibility="Collapsed"/>

        <Border Height="1" Background="{StaticResource Line}" Margin="0,12,0,6"/>
        <CheckBox x:Name="BgCheck" Content="Click when Minecraft is in the background" IsChecked="True"/>
        <CheckBox x:Name="TopCheck" Content="Keep this window on top"/>
      </StackPanel>
    </Border>

    <!-- Extras -->
    <Border Background="{StaticResource Card}" CornerRadius="10" Padding="16,14" Margin="0,12,0,0">
      <StackPanel>
        <TextBlock Text="EXTRAS" FontSize="11" FontWeight="SemiBold" Foreground="{StaticResource Muted}" Margin="0,0,0,8"/>
        <Grid Margin="0,4">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition Width="22"/>
          </Grid.ColumnDefinitions>
          <CheckBox x:Name="RandomCheck" Content="Random variation  &#177;" VerticalAlignment="Center" Margin="0"/>
          <TextBox x:Name="RandomBox" Grid.Column="1" Text="0.2"/>
          <TextBlock Grid.Column="2" Text="s" VerticalAlignment="Center" Margin="8,0,0,0" Foreground="{StaticResource Muted}"/>
        </Grid>
        <Grid Margin="0,8,0,4">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <CheckBox x:Name="AutoStopCheck" Content="Stop automatically after" VerticalAlignment="Center" Margin="0"/>
          <TextBox x:Name="AutoStopBox" Grid.Column="1" Text="30"/>
          <Button x:Name="AutoUnitBtn" Grid.Column="2" Content="minutes" Style="{StaticResource Btn}" Width="76" Height="34" Margin="8,0,0,0"/>
        </Grid>
      </StackPanel>
    </Border>

    <!-- Hotkeys -->
    <Border Background="{StaticResource Card}" CornerRadius="10" Padding="16,14" Margin="0,12,0,0">
      <StackPanel>
        <TextBlock Text="HOTKEYS" FontSize="11" FontWeight="SemiBold" Foreground="{StaticResource Muted}" Margin="0,0,0,8"/>
        <Grid Margin="0,4">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <TextBlock Text="Start / pause" VerticalAlignment="Center"/>
          <Button x:Name="BindStartBtn" Grid.Column="1" Content="Page Up" Style="{StaticResource Btn}" Width="140" Height="34"/>
        </Grid>
        <Grid Margin="0,8,0,4">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <TextBlock Text="Stop" VerticalAlignment="Center"/>
          <Button x:Name="BindStopBtn" Grid.Column="1" Content="Page Down" Style="{StaticResource Btn}" Width="140" Height="34"/>
        </Grid>
        <TextBlock x:Name="BindHint" Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,8,0,0"
                   Text="Click a button, then press the key you want. Mouse side buttons work too. Esc cancels."/>
      </StackPanel>
    </Border>

    <Button x:Name="StartBtn" Content="Start   (Page Up)" Style="{StaticResource Btn}" Background="#3BA55D"
            Height="48" FontSize="16" FontWeight="SemiBold" Margin="0,14,0,0"/>

    <TextBlock x:Name="TipText" Foreground="{StaticResource Muted}" FontSize="12" TextWrapping="Wrap" Margin="0,12,0,0"/>
  </StackPanel>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'StatusDot','StatusText','CountText','NextText','McText','MinusBtn','PlusBtn','CountBox',
               'ShortLabel','ShortBox','LongBox','PatternText','ErrorText','BgCheck','TopCheck','StartBtn',
               'BindStartBtn','BindStopBtn','BindHint','TipText',
               'RandomCheck','RandomBox','AutoStopCheck','AutoStopBox','AutoUnitBtn') {
    $ui[$n] = $win.FindName($n)
}

$inv     = [Globalization.CultureInfo]::InvariantCulture
$brushes = New-Object Windows.Media.BrushConverter
function Brush([string]$hex) { $brushes.ConvertFromString($hex) }
function Fmt([double]$n, [string]$f = '0.##') { $n.ToString($f, $inv) }

$script:keyStart = 0x21  # Page Up (default)
$script:keyStop  = 0x22  # Page Down (default)
$script:binding  = $null # 'Start' or 'Stop' while waiting for a key
$script:autoUnit = 'minutes'
$script:rng      = New-Object System.Random
$script:runStart = Get-Date
$script:runClicks = 0
$SettingsPath = Join-Path $PSScriptRoot 'autoklikker-settings.json'
$StartDelay = 5

$script:running   = $false
$script:nextClick = Get-Date
$script:inRound   = 0
$script:count     = 0
$script:prevStart = $false
$script:prevStop  = $false
$script:lastMcCheck = [DateTime]::MinValue
$script:settings  = $null

function Key-Name([int]$vk) {
    switch ($vk) {
        0x04 { return "Middle mouse" }
        0x05 { return "Mouse 4" }
        0x06 { return "Mouse 5" }
        0x21 { return "Page Up" }
        0x22 { return "Page Down" }
        0x2D { return "Insert" }
        0x2E { return "Delete" }
        0x24 { return "Home" }
        0x23 { return "End" }
        0x13 { return "Pause" }
        0x91 { return "Scroll Lock" }
        0x14 { return "Caps Lock" }
        0x20 { return "Space" }
        0x0D { return "Enter" }
        0x09 { return "Tab" }
    }
    if ($vk -ge 0x30 -and $vk -le 0x39) { return [string][char]$vk }
    if ($vk -ge 0x41 -and $vk -le 0x5A) { return [string][char]$vk }
    if ($vk -ge 0x60 -and $vk -le 0x69) { return "Numpad " + ($vk - 0x60) }
    if ($vk -ge 0x70 -and $vk -le 0x87) { return "F" + ($vk - 0x6F) }
    $k = [System.Windows.Input.KeyInterop]::KeyFromVirtualKey($vk)
    if ($k -ne [System.Windows.Input.Key]::None) { return $k.ToString() }
    return ("Key 0x{0:X2}" -f $vk)
}

function Update-KeyLabels {
    $s = Key-Name $script:keyStart
    $t = Key-Name $script:keyStop
    if ($script:binding -ne 'Start') { $ui.BindStartBtn.Content = $s }
    if ($script:binding -ne 'Stop')  { $ui.BindStopBtn.Content  = $t }
    $ui.StartBtn.Content = if ($script:running) { "Pause   ($s)" } else { "Start   ($s)" }
    if (-not $script:running) { $ui.NextText.Text = "Press Start or $s" }
    $ui.TipText.Text = "Tip: press F3+P in Minecraft so the game does not pause when you tab out. $t stops the clicker. The first click comes 5 seconds after you start."
}

function Begin-Binding([string]$which) {
    $script:binding = $which
    $btn = if ($which -eq 'Start') { $ui.BindStartBtn } else { $ui.BindStopBtn }
    $btn.Content = "Press a key ..."
    $btn.Background = Brush '#5865F2'
    $ui.BindHint.Text = "Press the key you want. Esc cancels."
    $ui.BindHint.Foreground = Brush '#E6E6E6'
    # Wait until every key/button is released, so the click on this button is not caught
    $script:bindArmed = $false
}

function End-Binding([string]$message) {
    $ui.BindStartBtn.Background = Brush '#3F4147'
    $ui.BindStopBtn.Background  = Brush '#3F4147'
    $script:binding = $null
    $ui.BindHint.Text = $message
    $ui.BindHint.Foreground = Brush '#9A9CA3'
    # Do not treat the key that was just bound as a hotkey press
    $script:prevStart = $true
    $script:prevStop  = $true
    Update-KeyLabels
}

# Called every tick while waiting for a new key
function Check-Binding {
    $down = @()
    for ($vk = 3; $vk -le 0xFE; $vk++) {
        # Skip left/right mouse (would break normal use) and generic Shift/Ctrl/Alt duplicates
        if ($vk -in 0x01, 0x02, 0x10, 0x11, 0x12) { continue }
        if ([Clicker]::GetAsyncKeyState($vk) -band 0x8000) { $down += $vk }
    }
    if (-not $script:bindArmed) {
        if ($down.Count -eq 0) { $script:bindArmed = $true }
        return
    }
    if ($down.Count -eq 0) { return }
    $vk = $down[0]
    if ($vk -eq 0x1B) { End-Binding "Cancelled."; return }
    $other = if ($script:binding -eq 'Start') { $script:keyStop } else { $script:keyStart }
    if ($vk -eq $other) {
        $ui.BindHint.Text = "$(Key-Name $vk) is already used. Press another key, or Esc to cancel."
        $script:bindArmed = $false
        return
    }
    if ($script:binding -eq 'Start') { $script:keyStart = $vk } else { $script:keyStop = $vk }
    End-Binding "Saved: $(Key-Name $vk). Click a button to change it again."
    Save-Settings
}

function Read-Number([string]$text, [double]$min, [double]$max) {
    $n = 0.0
    $t = $text.Trim().Replace(',', '.')
    if ([double]::TryParse($t, [Globalization.NumberStyles]::Float, $inv, [ref]$n) -and $n -ge $min -and $n -le $max) { return $n }
    return $null
}

# Reads and checks the fields. Returns $null and shows an error if something is wrong.
function Get-Settings {
    $errors = @()
    $clicks = Read-Number $ui.CountBox.Text 1 50
    if ($null -eq $clicks -or $clicks -ne [math]::Floor($clicks)) { $errors += "Clicks in a row must be a whole number from 1 to 50." }
    $short = Read-Number $ui.ShortBox.Text 0.1 600
    if ($null -eq $short) { $errors += "Time between clicks must be between 0.1 and 600 seconds." }
    $long = Read-Number $ui.LongBox.Text 0.1 3600
    if ($null -eq $long) { $errors += "Wait between rounds must be between 0.1 and 3600 seconds." }

    $randomOn = [bool]$ui.RandomCheck.IsChecked
    $random = 0.0
    if ($randomOn) {
        $random = Read-Number $ui.RandomBox.Text 0.01 60
        if ($null -eq $random) { $errors += "Random variation must be between 0.01 and 60 seconds." }
    }

    $autoOn = [bool]$ui.AutoStopCheck.IsChecked
    $auto = 0.0
    if ($autoOn) {
        if ($script:autoUnit -eq 'minutes') {
            $auto = Read-Number $ui.AutoStopBox.Text 0.1 1440
            if ($null -eq $auto) { $errors += "Auto-stop must be between 0.1 and 1440 minutes." }
        } else {
            $auto = Read-Number $ui.AutoStopBox.Text 1 100000
            if ($null -eq $auto -or $auto -ne [math]::Floor($auto)) { $errors += "Auto-stop must be a whole number of clicks from 1 to 100000." }
        }
    }

    $editable = -not $script:running
    $ui.RandomBox.IsEnabled   = $randomOn -and $editable
    $ui.AutoStopBox.IsEnabled = $autoOn -and $editable
    $ui.AutoUnitBtn.IsEnabled = $autoOn -and $editable

    if ($errors.Count -gt 0) {
        $ui.ErrorText.Text = $errors -join "`n"
        $ui.ErrorText.Visibility = 'Visible'
        $ui.PatternText.Text = ""
        return $null
    }
    $ui.ErrorText.Visibility = 'Collapsed'
    $c = [int]$clicks
    $ui.ShortBox.IsEnabled = ($c -gt 1) -and $editable
    $ui.ShortLabel.Opacity = if ($c -gt 1) { 1 } else { 0.4 }
    if ($c -eq 1) {
        $text = "1 click, then wait $(Fmt $long) s. Repeats."
    } else {
        $text = "$c clicks $(Fmt $short) s apart, then wait $(Fmt $long) s. Repeats."
    }
    if ($randomOn) { $text += " Every pause varies by up to $(Fmt $random) s." }
    if ($autoOn)   { $text += " Stops after $(Fmt $auto) $($script:autoUnit)." }
    $ui.PatternText.Text = $text
    return @{ Clicks = $c; Short = $short; Long = $long; RandomOn = $randomOn; Random = $random;
              AutoOn = $autoOn; Auto = $auto; AutoUnit = $script:autoUnit }
}

function Set-Inputs([bool]$enabled) {
    foreach ($n in 'MinusBtn','PlusBtn','CountBox','LongBox','BgCheck','BindStartBtn','BindStopBtn',
                   'RandomCheck','RandomBox','AutoStopCheck','AutoStopBox','AutoUnitBtn') { $ui[$n].IsEnabled = $enabled }
    $ui.ShortBox.IsEnabled = $enabled -and ($script:settings -eq $null -or $script:settings.Clicks -gt 1)
}

# Pause with optional random variation (never below 0.05 s)
function Get-Pause([double]$base) {
    if (-not $script:settings.RandomOn) { return $base }
    $delta = ($script:rng.NextDouble() * 2 - 1) * $script:settings.Random
    return [math]::Max(0.05, $base + $delta)
}

function Fmt-Time([TimeSpan]$t) {
    if ($t.TotalHours -ge 1) { return "{0}:{1:00}:{2:00}" -f [int][math]::Floor($t.TotalHours), $t.Minutes, $t.Seconds }
    return "{0}:{1:00}" -f $t.Minutes, $t.Seconds
}

# Settings file: remembers fields, checkboxes and hotkeys between runs
function Save-Settings {
    try {
        $o = [ordered]@{
            clicks = $ui.CountBox.Text; short = $ui.ShortBox.Text; long = $ui.LongBox.Text
            background = [bool]$ui.BgCheck.IsChecked; onTop = [bool]$ui.TopCheck.IsChecked
            randomOn = [bool]$ui.RandomCheck.IsChecked; random = $ui.RandomBox.Text
            autoStopOn = [bool]$ui.AutoStopCheck.IsChecked; autoStop = $ui.AutoStopBox.Text; autoStopUnit = $script:autoUnit
            keyStart = $script:keyStart; keyStop = $script:keyStop
        }
        $o | ConvertTo-Json | Set-Content -Path $SettingsPath -Encoding UTF8
    } catch { }
}

function Load-Settings {
    if (-not (Test-Path $SettingsPath)) { return }
    try {
        $o = Get-Content -Path $SettingsPath -Raw | ConvertFrom-Json
        if ($null -ne $o.clicks)   { $ui.CountBox.Text = [string]$o.clicks }
        if ($null -ne $o.short)    { $ui.ShortBox.Text = [string]$o.short }
        if ($null -ne $o.long)     { $ui.LongBox.Text  = [string]$o.long }
        if ($null -ne $o.random)   { $ui.RandomBox.Text = [string]$o.random }
        if ($null -ne $o.autoStop) { $ui.AutoStopBox.Text = [string]$o.autoStop }
        if ($o.autoStopUnit -in 'minutes','clicks') { $script:autoUnit = $o.autoStopUnit; $ui.AutoUnitBtn.Content = $o.autoStopUnit }
        if ($null -ne $o.background) { $ui.BgCheck.IsChecked = [bool]$o.background }
        if ($null -ne $o.onTop)      { $ui.TopCheck.IsChecked = [bool]$o.onTop }
        if ($null -ne $o.randomOn)   { $ui.RandomCheck.IsChecked = [bool]$o.randomOn }
        if ($null -ne $o.autoStopOn) { $ui.AutoStopCheck.IsChecked = [bool]$o.autoStopOn }
        $ks = [int]$o.keyStart; $kt = [int]$o.keyStop
        if ($ks -ge 3 -and $ks -le 0xFE -and $kt -ge 3 -and $kt -le 0xFE -and $ks -ne $kt) {
            $script:keyStart = $ks; $script:keyStop = $kt
        }
    } catch { }
}

function Start-Clicker {
    $s = Get-Settings
    if ($null -eq $s) { return }
    $script:settings  = $s
    $script:running   = $true
    $script:inRound   = 0
    $script:nextClick = (Get-Date).AddSeconds($StartDelay)
    $script:runStart  = Get-Date
    $script:runClicks = 0
    Set-Inputs $false
    Save-Settings
    $ui.StatusDot.Fill  = Brush '#3BA55D'
    $ui.StatusText.Text = "Running"
    $ui.StartBtn.Background = Brush '#F0B232'
    Update-KeyLabels
}

function Stop-Clicker([string]$label = "Paused") {
    $script:running = $false
    Set-Inputs $true
    $ui.StatusDot.Fill  = Brush '#F0B232'
    $ui.StatusText.Text = $label
    $ui.NextText.Text   = "Press Start or $(Key-Name $script:keyStart)"
    $ui.StartBtn.Background = Brush '#3BA55D'
    Update-KeyLabels
    [void](Get-Settings)
}

function Toggle-Clicker { if ($script:running) { Stop-Clicker } else { Start-Clicker } }

function Pressed([int]$vk) { ([Clicker]::GetAsyncKeyState($vk) -band 0x8000) -ne 0 }

function On-Tick {
    if ($script:binding) { Check-Binding; return }

    # Hotkeys (react once per key press)
    $start = Pressed $script:keyStart
    if ($start -and -not $script:prevStart) { Toggle-Clicker }
    $script:prevStart = $start
    $stop = Pressed $script:keyStop
    if ($stop -and -not $script:prevStop -and $script:running) { Stop-Clicker "Stopped" }
    $script:prevStop = $stop

    $now = Get-Date

    # Minecraft indicator, once a second
    if (($now - $script:lastMcCheck).TotalSeconds -ge 1) {
        $script:lastMcCheck = $now
        if ([Clicker]::MinecraftRunning()) {
            $ui.McText.Text = "Minecraft found"
            $ui.McText.Foreground = Brush '#3BA55D'
        } else {
            $ui.McText.Text = "Minecraft not found - start the game first"
            $ui.McText.Foreground = Brush '#F23F43'
        }
    }

    if (-not $script:running) { return }
    $cfg = $script:settings

    # Auto-stop
    $autoText = ""
    if ($cfg.AutoOn) {
        if ($cfg.AutoUnit -eq 'minutes') {
            $left = $script:runStart.AddMinutes($cfg.Auto) - $now
            if ($left.TotalSeconds -le 0) { Stop-Clicker "Done (auto-stop)"; return }
            $autoText = "   |   stops in $(Fmt-Time $left)"
        } else {
            $autoText = "   |   $([int]$cfg.Auto - $script:runClicks) clicks left"
        }
    }

    $wait = ($script:nextClick - $now).TotalSeconds
    if ($wait -gt 0) {
        $line = "Next click in $(Fmt $wait '0.0') s"
        if ($script:inRound -gt 0) { $line += "  (click $($script:inRound + 1) of $($cfg.Clicks))" }
        $ui.NextText.Text = $line + $autoText
        return
    }

    $clicked = $false
    if ([Clicker]::MinecraftFocused()) {
        [Clicker]::LeftClick(); $clicked = $true
    } elseif ($ui.BgCheck.IsChecked) {
        $clicked = [Clicker]::BackgroundClick()
    }

    if (-not $clicked) {
        $ui.NextText.Text = "Waiting for Minecraft ..." + $autoText
        return
    }

    $script:count++
    $script:runClicks++
    $ui.CountText.Text = if ($script:count -eq 1) { "1 click" } else { "$($script:count) clicks" }

    if ($cfg.AutoOn -and $cfg.AutoUnit -eq 'clicks' -and $script:runClicks -ge [int]$cfg.Auto) {
        Stop-Clicker "Done (auto-stop)"
        return
    }

    $script:inRound++
    if ($script:inRound -lt $cfg.Clicks) {
        $script:nextClick = (Get-Date).AddSeconds((Get-Pause $cfg.Short))
    } else {
        $script:inRound = 0
        $script:nextClick = (Get-Date).AddSeconds((Get-Pause $cfg.Long))
    }
}

# Wire up the window
$ui.StartBtn.Add_Click({ Toggle-Clicker })
$ui.MinusBtn.Add_Click({
    $n = Read-Number $ui.CountBox.Text 1 50
    if ($null -eq $n) { $n = 2 }
    $ui.CountBox.Text = [string][math]::Max(1, [int]$n - 1)
})
$ui.PlusBtn.Add_Click({
    $n = Read-Number $ui.CountBox.Text 1 50
    if ($null -eq $n) { $n = 1 }
    $ui.CountBox.Text = [string][math]::Min(50, [int]$n + 1)
})
foreach ($box in 'CountBox','ShortBox','LongBox','RandomBox','AutoStopBox') { $ui[$box].Add_TextChanged({ [void](Get-Settings) }) }
foreach ($cb in 'RandomCheck','AutoStopCheck') {
    $ui[$cb].Add_Checked({ [void](Get-Settings) })
    $ui[$cb].Add_Unchecked({ [void](Get-Settings) })
}
$ui.AutoUnitBtn.Add_Click({
    if ($script:autoUnit -eq 'minutes') { $script:autoUnit = 'clicks'; $ui.AutoStopBox.Text = '100' }
    else { $script:autoUnit = 'minutes'; $ui.AutoStopBox.Text = '30' }
    $ui.AutoUnitBtn.Content = $script:autoUnit
    [void](Get-Settings)
})
$win.Add_Closing({ Save-Settings })
$ui.BindStartBtn.Add_Click({ if (-not $script:running) { Begin-Binding 'Start' } })
$ui.BindStopBtn.Add_Click({ if (-not $script:running) { Begin-Binding 'Stop' } })
$ui.TopCheck.Add_Checked({ $win.Topmost = $true })
$ui.TopCheck.Add_Unchecked({ $win.Topmost = $false })

Load-Settings
[void](Get-Settings)
Update-KeyLabels

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(40)
$timer.Add_Tick({
    try { On-Tick }
    catch {
        $ui.ErrorText.Text = "Error: " + $_.Exception.Message
        $ui.ErrorText.Visibility = 'Visible'
    }
})
$timer.Start()

[void]$win.ShowDialog()
$timer.Stop()

} catch {
    Add-Type -AssemblyName PresentationFramework
    [System.Windows.MessageBox]::Show("Autoklikker could not start:`n`n$($_.Exception.Message)`n`nLine $($_.InvocationInfo.ScriptLineNumber)", "Autoklikker", 'OK', 'Error') | Out-Null
}
