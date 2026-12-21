<div align="center">

<img src="assets/banner.svg" alt="CS2 Windows Boost" width="100%">

<br><br>

![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=for-the-badge&labelColor=0d1117&logo=windows&logoColor=white)
![FACEIT](https://img.shields.io/badge/FACEIT-friendly-FF5500?style=for-the-badge&labelColor=0d1117)
![Undo](https://img.shields.io/badge/undo-1%20click-2EA44F?style=for-the-badge&labelColor=0d1117)
![License](https://img.shields.io/badge/license-MIT-30363d?style=for-the-badge&labelColor=0d1117)

**English** · [Türkçe](README.tr.md)

| [🚀<br>Install](#install) | [🧹<br>What it turns off](#debloat) | [🎮<br>Game mode](#session) | [⚙️<br>CS2 settings](#cs2) | [🟩<br>NVIDIA](#driver) | [📊<br>Benchmarks](#bench) | [↩️<br>Undo](#undo) |
|:-:|:-:|:-:|:-:|:-:|:-:|:-:|

</div>

---

<a id="install"></a>
## 🚀 Install

**Option 1 · one command, no Git needed.** Open **PowerShell** (Start → type `PowerShell`) and paste:

```powershell
iwr https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/main.zip -UseBasicParsing -OutFile $env:TEMP\cs2boost.zip; Expand-Archive $env:TEMP\cs2boost.zip $env:USERPROFILE\CS2-Windows-Boost -Force; & "$env:USERPROFILE\CS2-Windows-Boost\CS2-Windows-Boost-main\Run.bat"
```

It downloads the project to `%USERPROFILE%\CS2-Windows-Boost` and opens it. Run the same line again to update.

**Option 2 · one click.** [![Download ZIP](https://img.shields.io/badge/%E2%AC%87%EF%B8%8F-Download%20ZIP-FF5500?style=for-the-badge&labelColor=0d1117)](https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/main.zip)
Then right-click the ZIP → **Properties** → tick **Unblock** → extract → double-click **`Run.bat`**.

Click **Yes** on the administrator prompt. A menu opens, and nothing changes until you choose:

| Press | What happens |
|:-:|---|
| **1** or **3** | 👀 Preview: shows what would change |
| **2** | 🟢 Safe: removes clutter, you will not miss anything |
| **4** | 🔴 Aggressive: removes more, some Windows features stop working |
| **7** | ↩️ Puts everything back |

Then **restart your PC**.

<details>
<summary>🐙 Have Git? Clone instead</summary>

```powershell
git clone https://github.com/Zazzop/CS2-Windows-Boost; .\CS2-Windows-Boost\Run.bat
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

**How do I update?** Run the install command again. If you cloned with Git: `git -C CS2-Windows-Boost pull`

</details>

---

**Status:** backup, restore, statistics, driver and report logic have automated tests (`Invoke-Pester .\tests`). On every change GitHub also applies the Aggressive profile on a throwaway Windows Server machine, restores it and checks that nothing is left behind. A gaming PC and the FPS capture have not been tried yet, so please report problems.

Use at your own risk. Not affiliated with Valve, NVIDIA or FACEIT. [MIT license](LICENSE).
