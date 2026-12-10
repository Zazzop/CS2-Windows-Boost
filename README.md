<div align="center">

<img src="assets/banner.svg" alt="CS2 Windows Boost" width="100%">

<br><br>

![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=for-the-badge&labelColor=0d1117&logo=windows&logoColor=white)
![FACEIT](https://img.shields.io/badge/FACEIT-friendly-FF5500?style=for-the-badge&labelColor=0d1117)
![Undo](https://img.shields.io/badge/undo-1%20click-2EA44F?style=for-the-badge&labelColor=0d1117)
![License](https://img.shields.io/badge/license-MIT-30363d?style=for-the-badge&labelColor=0d1117)

**English** · [Türkçe](README.tr.md)

| [🖱️<br>GUI](#gui) | [🔥<br>Extreme](#extreme) | [🚀<br>Install](#install) | [🧹<br>What it turns off](#debloat) | [🎮<br>Game mode](#session) | [⚙️<br>CS2 settings](#cs2) | [🟩<br>NVIDIA](#driver) | [📊<br>Benchmarks](#bench) | [↩️<br>Undo](#undo) |
|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|

</div>

---

<a id="gui"></a>
## 🖱️ GUI edition

This is the `gui` branch: everything in one simple window. No typing, no menus.

<p align="center"><img src="assets/gui-en.png" alt="CS2 Windows Boost window" width="720"></p>

1. Paste the [install command](#install), or double-click **`GUI.bat`**, and click **Yes**
2. Click **Safe**, **Aggressive** or **Extreme**
3. Click **Preview** to see what changes, then **Apply**, and restart when it asks

The top card shows what FACEIT needs (Secure Boot, TPM, Memory Integrity) and whether the services for CS2, FACEIT and TeamSpeak are healthy: green is good, red needs attention. **Undo everything** puts it all back. The window follows your Windows language (English or Turkish).

<a id="extreme"></a>
## 🔥 What is different in this edition

The **Extreme** level is for **gaming-only PCs**. Do not use it on a work or school computer. The calmer version is on [`main`](https://github.com/Zazzop/CS2-Windows-Boost/tree/main).

Menu **9** applies everything in Aggressive plus the items below, and asks you to type `EXTREME` first. Antivirus, Windows Update, Memory Integrity and Secure Boot **still stay on**.

### 🧊 LTSC mode

Extreme now trims Windows close to an **LTSC** install: 161 settings and 22 background tasks. Diagnostics, troubleshooters, Phone Link, sync, hotspot, Miracast and more go off, and services are grouped into fewer `svchost` processes.

| ✅ Guaranteed to keep working | Why |
|---|---|
| 🎮 Steam and CS2 (VAC) | `Steam Client Service` is never touched |
| 🛡️ FACEIT | `FACEITService`, VBS (`HvHost`), Secure Boot, TPM, updates stay on |
| 🎧 TeamSpeak | Both Windows audio services stay on |

These services are on a protected list that a test checks. `.\Optimize.ps1 -Status` warns you if anything (this tool, another tool, or you) disabled one of them.

### ⚡ Input lag and performance

| Change | How sure are we? |
|---|---|
| 🔌 USB and PCIe power saving off, CPU at full speed (new power plan, plugged in only) | ✅ Real settings; no CS2 lag measurement. More heat and fan noise |
| 🐢 Windows power throttling off | ✅ Real setting; no CS2 measurement |
| 🎮 CS2 pinned to the powerful GPU (laptops with two GPUs) | ✅ Helps only if CS2 was on the weak GPU |
| 🕹️ Game Mode on | ➖ Measured difference was noise |
| 🎚️ Foreground priority, multimedia and network throttling | ❔ Unproven, popular in tuning guides |
| 🖱️ NVIDIA Reflex (set it in game) | ✅ The one with numbers: 16 → 11 ms on an RTX 3060 (NVIDIA's data) |

<details>
<summary>🔴 <b>What stops working</b> · read this</summary>

| Turned off | What you lose |
|---|---|
| 🖥️ Remote Desktop | Nobody can remote into this PC |
| 📁 File and printer sharing | Other PCs cannot open your shared folders |
| 📡 Network discovery, casting, hotspot | Seeing other devices, casting to a TV, sharing your internet |
| ☁️ OneDrive sync | Files stop syncing |
| 📋 Nearby sharing, cross-device clipboard | Phone and PC hand-off |
| 💡 Sensors | Auto brightness and screen rotation on laptops |
| 🪪 Smart cards, 🖨️ scanners, 👪 parental controls | Those features |
| 🩺 Troubleshooters and diagnostics | Windows "Troubleshoot" pages |
| 👆 Windows Hello biometrics | Fingerprint and face sign-in (PIN still works) |
| 📺 Miracast, Wi-Fi Direct, Mobile Hotspot | Those features |
| 📨 Mail / Calendar / People sync | Those apps |
| 🌐 IPv6 tunnels (Teredo) | Some VPNs and old Xbox networking |
| 🛠️ Remote management (WinRM, remote registry, work domain sign-in) | Managing this PC from another one |
| 💾 File History, Windows Backup, system images | Built-in backups (copy files by hand or use another tool) |
| 📋 Clipboard history (Win+V) | Past clips; Ctrl+C / Ctrl+V still work |
| 🔒 Dynamic Lock, WebDAV and iSCSI drives, Network Map | Those features |

</details>

<details>
<summary>🗑️ <b>Bloatware removal</b> · menu 6 and 10</summary>

Menu **6** offers 54 preinstalled apps, including Teams, Outlook, Phone Link, Media Player, Widgets, Xbox apps (breaks Game Pass), Candy Crush, TikTok, Netflix and others. It lists what it found and asks. Store, security app, drivers' panels and game runtimes are kept.

Menu **10** uninstalls OneDrive. It refuses if your Desktop, Documents or Pictures are stored in OneDrive.

Removed apps and OneDrive are **not** restored by menu 7.
</details>

> ⚠️ Not yet tried end to end on a real PC. Test on a spare machine or virtual machine first. Undo with menu **7** of **this** edition.

<a id="install"></a>
## 🚀 Install

**Option 1 · one command, no Git needed.** Open **PowerShell** (Start → type `PowerShell`) and paste:

```powershell
iwr https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/gui.zip -UseBasicParsing -OutFile $env:TEMP\cs2boost.zip; Expand-Archive $env:TEMP\cs2boost.zip $env:USERPROFILE\CS2-Boost-GUI -Force; & "$env:USERPROFILE\CS2-Boost-GUI\CS2-Windows-Boost-gui\GUI.bat"
```

It downloads the project to `%USERPROFILE%\CS2-Boost-GUI` and opens it. Run the same line again to update.

**Option 2 · one click.** [![Download ZIP](https://img.shields.io/badge/%E2%AC%87%EF%B8%8F-Download%20ZIP-FF5500?style=for-the-badge&labelColor=0d1117)](https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/gui.zip)
Then right-click the ZIP → **Properties** → tick **Unblock** → extract → double-click **`GUI.bat`**.

Click **Yes** on the administrator prompt and the window above opens. Prefer text? `Run.bat` still opens the old menu, and nothing changes until you choose:

| Press | What happens |
|:-:|---|
| **1** or **3** | 👀 Preview: shows what would change |
| **2** | 🟢 Safe: removes clutter, you will not miss anything |
| **4** | 🔴 Aggressive: removes more, some Windows features stop working |
| **7** | ↩️ Puts everything back |
| **8** / **9** | 🔥 Preview / apply **Extreme** |
| **10** | ☁️ Uninstall OneDrive |

Then **restart your PC**.

<details>
<summary>🐙 Have Git? Clone instead</summary>

```powershell
git clone -b gui https://github.com/Zazzop/CS2-Windows-Boost CS2-Boost-GUI; .\CS2-Boost-GUI\GUI.bat
```

</details>

## 🛡️ Your safety

| ✅ Always stays on | |
|---|---|
| 🦠 Antivirus (Defender) and firewall | 🔄 Windows Update |
| 🔒 Memory Integrity, Secure Boot, TPM (FACEIT needs these) | 🔊 Sound and internet |

Every setting is backed up before it changes. Nothing is injected into the game.

<a id="debloat"></a>
## 🧹 What it turns off

Click a line to open it.

<details>
<summary>📢 <b>Ads and suggestions</b> · Safe</summary>

Apps that install themselves, suggestions in Start and Settings, tips popups, lock screen tips, ads in File Explorer, "finish setting up your PC" screens.
</details>

<details>
<summary>🕵️ <b>Tracking</b> · Safe</summary>

Telemetry service, advertising ID, activity history, typing and handwriting collection, feedback popups, and 9 hidden background tasks that gather usage data.
</details>

<details>
<summary>🔎 <b>Web junk in Start search</b> · Safe</summary>

Bing results and web suggestions. Searching your own PC still works.
</details>

<details>
<summary>🧠 <b>Things eating RAM</b> · Safe</summary>

Widgets and News, Edge running after you close it, Game Bar background recording.
Edge will show "managed by your organization". That is only because of these two settings.
</details>

<details>
<summary>🖱️ <b>Gaming annoyances</b> · Safe</summary>

Mouse acceleration, and the Sticky Keys / Filter Keys popups that can appear mid-round when you hold or tap Shift.
</details>

<details>
<summary>🔴 <b>Extra, only in Aggressive</b> · read before choosing</summary>

| Turned off | What stops working |
|---|---|
| 🎮 Xbox services | **Game Pass** and Xbox games |
| 🖨️ Printing | **All printing**, including Print to PDF |
| 🔍 Search indexing | Search gets slower |
| 📍 Location, phone, SMS | Maps location, Find my device, texting from PC |
| 📱 Store apps in background | Their notifications |
| 🤖 Recall, Copilot sidebar, Cortana | Those assistants |
| 🌐 Chrome in background | Chrome closes fully (shows "managed") |
| 🧪 Insider service | **Windows Insider** builds |
| 🐞 Error reporting | Crash reports to Microsoft |
| ✨ Animations and transparency | Windows looks plainer |

</details>

<details>
<summary>🗑️ <b>Preinstalled apps</b> · menu option 6, asks first</summary>

News, Weather, Solitaire, Clipchamp, Maps, Skype, People, Tips, 3D Viewer, Cortana, Copilot, Dev Home and others (20 in total). Their data is deleted; reinstall from Microsoft Store if you want one back.
</details>

<details>
<summary>⏱️ <b>Programs that start with Windows</b> · menu option 5</summary>

Shows your startup list and you pick which ones to disable.
</details>

The exact list of every setting is in [`src/tweaks.psd1`](src/tweaks.psd1). Delete a line to skip it.

> 💡 **What to expect:** this frees memory and stops background work, which you notice most with 8 to 16 GB RAM. I found no controlled test showing that turning off services raises FPS. For FPS, change the [CS2 settings](#cs2).

<a id="session"></a>
## 🎮 Game mode: before a match

Double-click **`GameSession.bat`** (normally, not as administrator). It shows background apps such as OneDrive, Teams, Spotify and other game launchers, asks, closes them, starts CS2, and reopens them when you quit. Browsers and Discord are left alone.

<a id="cs2"></a>
## ⚙️ CS2 settings

| Setting | Choose | Why |
|---|---|---|
| 🌑 Global Shadow Quality | Low / Medium | Very High costs about 22 % FPS |
| 🪞 Multisampling (MSAA) | CMAA2 or 2x | 4x costs about 12 %, 8x about 18 % |
| 🌫️ Ambient Occlusion | Off | about 5 % |
| 🎨 Shader Detail | Low | about 5 % |
| ⚡ NVIDIA Reflex | On | less input delay |

Numbers from [ThourCS2, 2025](https://x.com/ThourCS2/status/1959911437918216201), read through search summaries.

<details>
<summary>🖥️ Monitor, launch option and NVIDIA panel</summary>

- **G-Sync monitor:** G-Sync on, V-Sync on in NVIDIA settings (off in game), Reflex on
- **No G-Sync:** V-Sync off, Reflex on
- **Launch option:** `+exec autoexec`, after copying [`cs2/autoexec.cfg`](cs2/autoexec.cfg) to `...\Counter-Strike Global Offensive\game\csgo\cfg\`
- **Do not use:** `-tickrate`, `-threads`, `-allow_third_party_software`
- **NVIDIA settings for cs2.exe:** Low Latency Mode off, Texture filtering "High performance", Threaded optimization auto

</details>

<a id="driver"></a>
## 🟩 NVIDIA driver

| Your card (Windows 11) | Install | If it causes problems |
|---|---|---|
| **RTX 50** | **621.47** | 617.42 |
| **RTX 40** | **621.47** | 617.42 |
| **RTX 30** | **621.47** | 617.42 |
| RTX 20 / GTX 16 | **621.47** | 617.42 |
| GTX 10 and older | **582.78** | |

*Checked 2026-12-08.* No driver is proven faster in CS2; these are chosen for security and support. Run `.\Driver.ps1` to check yours. [Evidence →](docs/DRIVERS.md)

<a id="bench"></a>
## 📊 Before / after benchmarks

| Card | Change | Before | After | Who measured |
|---|---|---|---|---|
| RTX 3060 | Reflex off → on (delay) | 16 ms | **11 ms** | NVIDIA, 2023 |
| RTX 4070 | Reflex off → on (delay) | 10 ms | **8 ms** | NVIDIA, 2023 |
| RTX 5070 | Driver hotfix (1% low) | 297.1 FPS | **331.6 FPS** | one tester, 2025 |

⚠️ These are **not** results of this tool. It has not been benchmarked yet. [All data →](docs/BENCHMARKS.md)

<details>
<summary>🧪 Measure your own PC (administrator PowerShell, CS2 on a benchmark map)</summary>

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps
.\Optimize.ps1 -Profile Aggressive      # restart Windows afterwards
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after     # report with a chart
```

Uses [Intel PresentMon](https://github.com/GameTechDev/PresentMon), downloaded once and checked against a fixed SHA-256.
</details>

<details>
<summary>🧯 Popular tweaks left out on purpose</summary>

| Tweak | Why not |
|---|---|
| `bcdedit` timer tricks | [Microsoft: for debugging only](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/bcdedit--set) |
| Disabling the page file | [Can cause crashes](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/introduction-to-the-page-file) |
| Disabling SysMain | [Mixed results](https://www.windowslatest.com/2026/10/26/everyone-says-disabling-sysmain-speeds-up-windows-11-so-i-benchmarked-it-on-two-pcs-k4l9/) |
| Disabling Memory Integrity | Breaks FACEIT and weakens security |
| RAM "cleaners", MPO and Nagle hacks | No good evidence |

</details>

<a id="undo"></a>
## ↩️ Undo

Open `Run.bat` and press **7**, then restart. Settings, tasks and startup choices come back. Removed apps do not: reinstall them from Microsoft Store.

<details>
<summary>❓ Questions</summary>

**Will I get banned?** The tool changes Windows settings only. It does not touch game files or memory.

**Where is the backup?** `%LOCALAPPDATA%\CS2Boost\state.json`

**The prompt asked for another account's password.** Then personal settings go to that account. Sign in with an administrator account instead.

**How do I update?** `git -C CS2-Boost-Extreme pull`

</details>

---

**Status:** backup, restore, statistics, driver and report logic have automated tests (`Invoke-Pester .\tests`). Applying a full profile on a real PC and the FPS capture have not been tried yet, so please report problems.

Use at your own risk. Not affiliated with Valve, NVIDIA or FACEIT. [MIT license](LICENSE).
