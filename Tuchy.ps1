<#
.SYNOPSIS
    Tuchy — Toggle your Windows touch screen with a keyboard shortcut.
.DESCRIPTION
    Press Ctrl+Alt+T to toggle the Windows touch screen on/off.
    Green tray icon = touch ON, Red tray icon = touch OFF.
    Right-click the tray icon for options including auto-start.
.NOTES
    Requires Administrator privileges to enable/disable hardware.
    https://github.com/mahammadanish321/tuchy
#>

# ── Prevent duplicate instances ──
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Global\Tuchy_Mutex", [ref]$createdNew)
if (-not $createdNew) {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show(
        "Tuchy is already running in the system tray.",
        "Tuchy",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    ) | Out-Null
    exit
}

# ── Self-elevate to Administrator ──
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)
if (-not $isAdmin) {
    try {
        Start-Process powershell.exe -ArgumentList `
            "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$($MyInvocation.MyCommand.Path)`"" `
            -Verb RunAs -WindowStyle Hidden
    } catch {
        # User declined UAC
    }
    $mutex.ReleaseMutex(); $mutex.Dispose()
    exit
}

# ── Load assemblies ──
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ── C# form class for global hotkey interception ──
Add-Type @"
using System;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public class HotKeyForm : Form {
    [DllImport("user32.dll")]
    public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

    [DllImport("user32.dll")]
    public static extern bool UnregisterHotKey(IntPtr hWnd, int id);

    public event EventHandler HotKeyPressed;

    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x0312) {
            var handler = HotKeyPressed;
            if (handler != null) handler(this, EventArgs.Empty);
        }
        base.WndProc(ref m);
    }

    protected override void SetVisibleCore(bool value) {
        base.SetVisibleCore(false);
    }
}
"@ -ReferencedAssemblies System.Windows.Forms

# ══════════════════════════════════════════════════════════════
#  Touch Screen Device Functions
# ══════════════════════════════════════════════════════════════

function Get-TouchDevice {
    Get-PnpDevice -ErrorAction SilentlyContinue |
        Where-Object {
            $_.FriendlyName -like '*touch screen*' -and
            $_.InstanceId -notlike '*SPACEDESK*'
        }
}

function Get-TouchState {
    $device = Get-TouchDevice | Select-Object -First 1
    if ($null -eq $device) { return $null }
    return ($device.Status -eq 'OK')
}

function Set-TouchState {
    param([bool]$Enable)
    $devices = Get-TouchDevice
    foreach ($d in $devices) {
        if ($Enable) {
            pnputil /enable-device $d.InstanceId | Out-Null
        } else {
            pnputil /disable-device $d.InstanceId | Out-Null
        }
    }
}

# ══════════════════════════════════════════════════════════════
#  Tray Icon Rendering
# ══════════════════════════════════════════════════════════════

function New-TrayIcon {
    param([bool]$Enabled)

    $bmp = New-Object System.Drawing.Bitmap(32, 32)
    $g   = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode     = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Circle background: green (ON) or red (OFF)
    $color = if ($Enabled) {
        [System.Drawing.Color]::FromArgb(76, 175, 80)
    } else {
        [System.Drawing.Color]::FromArgb(244, 67, 54)
    }
    $bgBrush = New-Object System.Drawing.SolidBrush($color)
    $g.FillEllipse($bgBrush, 1, 1, 30, 30)

    # "T" letter centered
    $font = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
    $sf   = New-Object System.Drawing.StringFormat
    $sf.Alignment     = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $rect = New-Object System.Drawing.RectangleF(0, -1, 32, 32)
    $g.DrawString('T', $font, [System.Drawing.Brushes]::White, $rect, $sf)

    # Diagonal strikethrough when disabled
    if (-not $Enabled) {
        $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 2.5)
        $g.DrawLine($pen, 5, 27, 27, 5)
        $pen.Dispose()
    }

    $font.Dispose(); $sf.Dispose(); $bgBrush.Dispose(); $g.Dispose()

    $icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
    $bmp.Dispose()
    return $icon
}

# ══════════════════════════════════════════════════════════════
#  Verify touch screen exists
# ══════════════════════════════════════════════════════════════

$touchDevice = Get-TouchDevice | Select-Object -First 1
if ($null -eq $touchDevice) {
    [System.Windows.Forms.MessageBox]::Show(
        "No touch screen device was found on this computer.`nTuchy will exit.",
        "Tuchy — Error",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Error
    ) | Out-Null
    $mutex.ReleaseMutex(); $mutex.Dispose()
    exit 1
}

# ══════════════════════════════════════════════════════════════
#  Application State
# ══════════════════════════════════════════════════════════════

$script:touchEnabled = Get-TouchState

# ── Hidden form for message loop ──
$form = New-Object HotKeyForm
$form.ShowInTaskbar = $false

# ── NotifyIcon (system tray) ──
$trayIcon = New-Object System.Windows.Forms.NotifyIcon
$trayIcon.Visible = $true

function Update-TrayState {
    $state = if ($script:touchEnabled) { "ON" } else { "OFF" }
    $trayIcon.Icon = New-TrayIcon -Enabled $script:touchEnabled
    $trayIcon.Text = "Tuchy — Touch: $state`nCtrl+Alt+T to toggle"
}
Update-TrayState

# ── Toggle action ──
function Invoke-Toggle {
    $newState = -not $script:touchEnabled
    Set-TouchState -Enable $newState
    Start-Sleep -Milliseconds 500
    # Re-read actual device state
    $script:touchEnabled = Get-TouchState
    Update-TrayState
    $state = if ($script:touchEnabled) { "ON ✓" } else { "OFF ✗" }
    $trayIcon.ShowBalloonTip(
        2000, "Tuchy",
        "Touch screen is now $state",
        [System.Windows.Forms.ToolTipIcon]::Info
    )
}

# ══════════════════════════════════════════════════════════════
#  Context Menu
# ══════════════════════════════════════════════════════════════

$menu = New-Object System.Windows.Forms.ContextMenuStrip

# Toggle item
$toggleItem      = New-Object System.Windows.Forms.ToolStripMenuItem
$toggleItem.Text = "Toggle Touch Screen  (Ctrl+Alt+T)"
$toggleItem.Font = New-Object System.Drawing.Font($toggleItem.Font, [System.Drawing.FontStyle]::Bold)
$toggleItem.Add_Click({ Invoke-Toggle })

# Separator
$sep = New-Object System.Windows.Forms.ToolStripSeparator

# Startup toggle
$startupItem      = New-Object System.Windows.Forms.ToolStripMenuItem
$startupItem.Text = "Run at Startup"
$startupLnk       = [System.IO.Path]::Combine([Environment]::GetFolderPath('Startup'), 'Tuchy.lnk')
$startupItem.Checked = [System.IO.File]::Exists($startupLnk)

$startupItem.Add_Click({
    $lnkPath = [System.IO.Path]::Combine([Environment]::GetFolderPath('Startup'), 'Tuchy.lnk')
    if ([System.IO.File]::Exists($lnkPath)) {
        [System.IO.File]::Delete($lnkPath)
        $startupItem.Checked = $false
        $trayIcon.ShowBalloonTip(2000, "Tuchy", "Removed from startup.", [System.Windows.Forms.ToolTipIcon]::Info)
    } else {
        $vbsPath  = [System.IO.Path]::Combine($PSScriptRoot, 'Launch-Tuchy.vbs')
        $ws       = New-Object -ComObject WScript.Shell
        $shortcut = $ws.CreateShortcut($lnkPath)
        $shortcut.TargetPath       = $vbsPath
        $shortcut.WorkingDirectory = $PSScriptRoot
        $shortcut.Description      = "Tuchy — Touch Screen Toggle"
        $shortcut.Save()
        [System.Runtime.InteropServices.Marshal]::ReleaseComObject($ws) | Out-Null
        $startupItem.Checked = $true
        $trayIcon.ShowBalloonTip(2000, "Tuchy", "Will start automatically on login.", [System.Windows.Forms.ToolTipIcon]::Info)
    }
})

# Exit
$exitItem      = New-Object System.Windows.Forms.ToolStripMenuItem
$exitItem.Text = "Exit"
$exitItem.Add_Click({
    [HotKeyForm]::UnregisterHotKey($form.Handle, 1)
    $trayIcon.Visible = $false
    $trayIcon.Dispose()
    $mutex.ReleaseMutex(); $mutex.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

$menu.Items.Add($toggleItem) | Out-Null
$menu.Items.Add($sep)        | Out-Null
$menu.Items.Add($startupItem)| Out-Null
$menu.Items.Add($exitItem)   | Out-Null
$trayIcon.ContextMenuStrip = $menu

# Double-click tray icon to toggle
$trayIcon.Add_DoubleClick({ Invoke-Toggle })

# ══════════════════════════════════════════════════════════════
#  Register Global Hotkey: Ctrl + Alt + T
# ══════════════════════════════════════════════════════════════

$MOD_ALT      = 0x0001
$MOD_CTRL     = 0x0002
$MOD_NOREPEAT = 0x4000
$VK_T         = 0x54

$registered = [HotKeyForm]::RegisterHotKey(
    $form.Handle, 1,
    ($MOD_CTRL -bor $MOD_ALT -bor $MOD_NOREPEAT),
    $VK_T
)

if (-not $registered) {
    $trayIcon.ShowBalloonTip(
        3000, "Tuchy",
        "Could not register Ctrl+Alt+T — another app may be using it.",
        [System.Windows.Forms.ToolTipIcon]::Warning
    )
}

# Handle the hotkey event
$form.Add_HotKeyPressed({ Invoke-Toggle })

# ── Startup balloon ──
$state = if ($script:touchEnabled) { "ON ✓" } else { "OFF ✗" }
$trayIcon.ShowBalloonTip(
    3000, "Tuchy",
    "Running in system tray.`nTouch: $state`nPress Ctrl+Alt+T to toggle.",
    [System.Windows.Forms.ToolTipIcon]::Info
)

# ══════════════════════════════════════════════════════════════
#  Run message loop (blocks until Application.Exit)
# ══════════════════════════════════════════════════════════════
[System.Windows.Forms.Application]::Run($form)
