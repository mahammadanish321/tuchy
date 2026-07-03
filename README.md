<p align="center">
  <h1 align="center">👆 Tuchy</h1>
  <p align="center">
    <b>Toggle your Windows touch screen on/off with a single keyboard shortcut.</b>
    <br/>
    Lightweight · Runs in System Tray · Starts with Windows
  </p>
</p>

<p align="center">
  <a href="https://github.com/mahammadanish321/tuchy/archive/refs/heads/main.zip">
    <img src="https://img.shields.io/badge/⬇_Download-Tuchy-blue?style=for-the-badge&logo=windows" alt="Download Tuchy" />
  </a>
</p>

---

## ✨ Features

- **⌨️ Global Hotkey** — Press `Ctrl + Alt + T` anywhere to toggle touch screen
- **🟢🔴 Tray Icon** — Green = touch ON, Red = touch OFF — always visible at a glance
- **🚀 Lightweight** — Pure PowerShell, no install needed, ~12 KB total
- **🔁 Auto-Start** — One-click option to run on every login
- **🔒 Single Instance** — Prevents duplicate processes automatically
- **🎯 Smart Detection** — Finds your real touch screen device automatically

---

## ⬇️ Download & Setup

### Option 1: Download ZIP (Easiest)

1. **[📥 Click here to download Tuchy](https://github.com/mahammadanish321/tuchy/archive/refs/heads/main.zip)**
2. Extract the ZIP to any folder (e.g., `C:\Tuchy`)
3. Double-click **`Launch-Tuchy.vbs`**
4. Click **Yes** on the admin prompt — done!

### Option 2: Git Clone

```bash
git clone https://github.com/mahammadanish321/tuchy.git
```

Then double-click **`Launch-Tuchy.vbs`** inside the folder.

---

## 🚀 How to Use

| Action | How |
|---|---|
| **Toggle touch screen** | Press **`Ctrl + Alt + T`** |
| **Toggle via tray** | Double-click the **T** icon in the system tray |
| **See options** | Right-click the **T** tray icon |
| **Start with Windows** | Right-click tray → check **"Run at Startup"** |
| **Exit Tuchy** | Right-click tray → **"Exit"** |

### Tray Icon States

| Icon | Meaning |
|---|---|
| 🟢 **T** | Touch screen is **ON** |
| 🔴 **T̶** | Touch screen is **OFF** |

> **💡 Tip:** The tray icon may be hidden — click the **^** arrow in the taskbar to find it.

---

## 📋 Requirements

- ✅ Windows 10 / 11
- ✅ A laptop or device with a touch screen
- ✅ PowerShell 5.1 (pre-installed on all Windows 10/11)
- ✅ Administrator privileges (auto-prompted)

---

## 📁 Files

| File | Description |
|---|---|
| `Tuchy.ps1` | Main application script |
| `Launch-Tuchy.vbs` | Silent launcher (no console window) |
| `README.md` | This file |

---

## ❓ Troubleshooting

| Problem | Solution |
|---|---|
| **Nothing appears in tray** | Right-click `Tuchy.ps1` → "Run with PowerShell" to see error messages |
| **"No touch screen found"** | Your device doesn't have a compatible HID touch screen |
| **Hotkey doesn't work** | Another app may have registered Ctrl+Alt+T. Close it and restart Tuchy |
| **"Already running"** | Check the system tray (click **^** arrow) for the existing instance |
| **Touch screen won't toggle** | Make sure you clicked **Yes** on the admin (UAC) prompt |

---

## 🛠️ How It Works

Tuchy uses Windows' built-in `pnputil` command to enable/disable the HID-compliant touch screen device. It runs as a hidden system tray application with a global keyboard hook for the `Ctrl+Alt+T` shortcut.

**Technical details:**
- Uses `pnputil /disable-device` and `/enable-device` for reliable hardware toggling
- Registers a global hotkey via Win32 `RegisterHotKey` API
- Creates a `NotifyIcon` in the system tray with dynamic icons
- Self-elevates to Administrator (required for device management)
- Mutex-based single instance protection

---

## 📜 License

MIT License — free for personal and commercial use.

---

<p align="center">
  Made with ❤️ for people who sometimes need their touch screen off.
  <br/>
  ⭐ Star this repo if Tuchy helped you!
</p>
