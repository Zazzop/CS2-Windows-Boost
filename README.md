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
| **8** | ⚡ High performance power plan, only if you ask for it ([why not by default](#left-out)) |
| **9** | 🧽 Puts back only what an older version changed and this one no longer does |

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
| 🔒 Secure Boot, TPM, VBS and Memory Integrity | 🔊 Sound and internet |
| ⚡ Your power plan stays as it is | 🎮 Your CS2 settings stay as they are |

[FACEIT needs](https://support.faceit.com/hc/en-us/articles/23117181142556-Windows-Security-Requirements-FAQ) Secure Boot and TPM 2.0, is adding VBS and IOMMU in waves, and [may ask you](https://support.faceit.com/hc/en-us/articles/8546882512284) for Memory Integrity.

All originals are saved before the first change, and Undo reads every value back before it says "Restored". Nothing is injected into the game.

<a id="debloat"></a>
## 🧹 What it turns off

Click a line to open it.

<details>
<summary>📢 <b>Ads and suggestions</b> · Safe</summary>

Apps that install themselves, suggestions in Start and Settings, tips popups, lock screen tips, ads in File Explorer, "finish setting up your PC" screens.
</details>

<details>
<summary>🕵️ <b>Tracking</b> · Safe</summary>

Optional diagnostic data, advertising ID, activity history, typing and handwriting collection, feedback popups, and 7 hidden background tasks that gather usage data.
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

The Sticky Keys / Filter Keys popups that can appear mid-round when you hold or tap Shift. If you use Sticky Keys or changed these settings yourself, they stay as they are.
Mouse acceleration on the desktop. CS2 aim reads the mouse directly, so it feels the same.
</details>

<details>
<summary>🔴 <b>Extra, only in Aggressive</b> · read before choosing</summary>

| Turned off | What stops working |
|---|---|
| 📡 Telemetry service | Optional data uploads. Can delay [Secure Boot certificate updates](https://support.microsoft.com/en-us/help/5062713) that Microsoft rolls out in steps |
| 🎮 Xbox services | **Game Pass** and Xbox games |
| 🖨️ Printing | **All printing**, including Print to PDF |
| 🔍 Search indexing | Search gets slower |
| 📍 Location, phone, SMS | Maps location, Find my device, texting from PC |
| 📱 Store apps in background | Their notifications |
| 🌐 Chrome in background | Chrome closes fully (shows "managed") |
| 🧪 Insider service | **Windows Insider** builds |
| ✨ Animations and transparency | Windows looks plainer |

</details>

<details>
<summary>🎛️ <b>Single extras, in no profile</b> · by name</summary>

| Name | What it does |
|---|---|
| `svc.WerSvc`, `bg.wer` | No crash reports. Harder to find out why CS2 or a driver crashed |
| `ai.recall` | Recall off. **Deletes saved Recall snapshots**, and Undo cannot bring those back |
| `svc.dmwappushservice` | Push messages for managed PCs. Idle on a home PC |
| `priv.consumer` | No promoted apps. Windows obeys this only on Enterprise and Education |

```powershell
.\Optimize.ps1 -Optional svc.WerSvc,bg.wer    # administrator PowerShell, Undo works as usual
```
</details>

<details>
<summary>🗑️ <b>Preinstalled apps</b> · menu option 6, asks first</summary>

News, Weather, Solitaire, Clipchamp, Maps, Skype, People, Tips, 3D Viewer, Cortana, Copilot, Dev Home and others (20 in total). Their data is deleted; reinstall from Microsoft Store if you want one back.
</details>

<details>
<summary>⏱️ <b>Programs that start with Windows</b> · menu option 5</summary>

Shows the programs from the registry and from both Startup folders, and you pick which ones to disable. Store apps such as Teams or Phone Link are in Windows Settings > Apps > Startup.
</details>

The exact list of every setting is in [`src/tweaks.psd1`](src/tweaks.psd1); `.\Optimize.ps1 -List` shows it with the reason and the source. To skip one, move its line to the `Retired` list in that file, so that Undo still knows it.

> 💡 **What to expect:** this frees memory and stops background work, which you notice most with 8 to 16 GB RAM. No test that I found shows that any of these changes raises FPS in CS2. For FPS, change the [CS2 settings](#cs2).

<a id="session"></a>
## 🎮 Game mode: before a match

Double-click **`GameSession.bat`** (normally, not as administrator). It shows background apps such as OneDrive, Teams, Spotify and other game launchers, asks, closes them, starts CS2, and reopens them when you quit. Browsers and Discord are left alone, and sync apps are never forced to stop in the middle of an upload.

<a id="cs2"></a>
## ⚙️ CS2 settings

| Setting | Choose | Cost in average FPS |
|---|---|---|
| 🌑 Global Shadow Quality | Low / Medium | Medium 2 %, Very High 10 to 22 % |
| 🪞 Multisampling (MSAA) | CMAA2 or 2x | CMAA2 1 %, 2x 4 to 10 %, 4x 6 to 12 %, 8x 12 to 18 % |
| ✨ Particle Detail | Low | Medium 4 %, Very High 10 % |
| 🧱 Model / Texture Detail | Low | Medium 3 %, High 5 to 9 % |
| 🎨 Shader Detail, 🌫️ Ambient Occlusion | Low, Off | 1 to 2 % each |
| 🕴️ Dynamic Shadows | All | under 1 %. The game itself warns that "Sun Only" can be a disadvantage |
| 🔆 Boost Player Contrast | On | none measured |
| ⚡ NVIDIA Reflex | On, or measure it | see below |

Two testers, both at 1280x960: [9Erza, April 2026](https://github.com/9Erza/CS2-Optimization-Guide) (Ryzen 7 7800X3D, RX 9070 XT, 3 runs each) and [ThourCS2, August 2025](https://cybersport.metaratings.ru/news/thour-raskryl-vliyanie-nastroek-grafiki-na-proizvoditelnost-v-cs2-516027/) (Ryzen 7 9800X3D, RTX 5070). 9Erza compares with the lowest value; ThourCS2 does not say what it compares with. In the 2026 test the 1% lows hardly moved: only Trilinear texture filtering (6.5 %) and Very High particles (4.5 %) cost more than noise there. A slower graphics card pays more.

<details>
<summary>⚡ <b>Reflex or <code>-noreflex</code>?</b> The evidence points both ways</summary>

- **For Reflex:** NVIDIA measured lower latency with it, a recent outside test agrees, and [Valve recommends](https://steamdb.info/patchnotes/14836768) G-Sync, V-Sync and Reflex together.
- **For `-noreflex`:** a [report from June 2025](https://en.gamegpu.com/news/zhelezo/reflex-v-cs2-vyzyvaet-padenie-proizvoditelnosti-i-nestabilnyj-fps) shows much better 1% lows with Reflex off and the FPS limit set in the driver. Hardware is not stated and latency was not measured. A rough camera test from the 2023 beta saw a little more latency with Reflex.
- **No difference:** [one player's test](https://steamcommunity.com/workshop/filedetails/discussion/3240880604/4851030327581271338/?l=english) from October 2024 has the same FPS with and without it.
- I found **no measurement** of the latency of `-noreflex` plus Ultra Low Latency in CS2.

With Reflex on, the driver's Low Latency Mode [is ignored](https://www.nvidia.com/en-us/geforce/guides/system-latency-optimization-guide/). If you use `-noreflex`, set it to On or Ultra. Then measure both on your PC. [All numbers](docs/BENCHMARKS.md). This tool never changes either.

</details>

<details>
<summary>🖥️ Monitor, launch option and NVIDIA App</summary>

- **G-Sync monitor, no tearing:** G-Sync on, V-Sync on in the NVIDIA App (off in game), Reflex on. The FPS limit is then set for you. [Slightly more latency](https://www.nvidia.com/en-us/geforce/guides/system-latency-optimization-guide/) than uncapped
- **Lowest latency:** V-Sync off and `fps_max 0`. You will see tearing
- **`fps_max` works at game start and in the main menu.** CS2 [ignores changes](https://www.dust2.us/news/64709/ancient-visual-upgrades-night-time-maps-new-armory-skin-arrive-in-august-14th-cs2-update) while you are on a server
- **Launch option:** `+exec autoexec`, after copying [`cs2/autoexec.cfg`](cs2/autoexec.cfg) to `...\Counter-Strike Global Offensive\game\csgo\cfg\`
- **No effect or no evidence:** `-tickrate`, `-threads`, `-high`. **Do not use:** `-allow_third_party_software` (can lower your trust score)
- **NVIDIA App > Graphics > Program Settings > Counter-Strike 2:** leave everything at default, Low Latency Mode as described above. The old Control Panel [was retired in May 2026](https://www.nvidia.com/en-us/geforce/news/007-first-light-geforce-game-ready-driver/); it still works if you have it

</details>

<a id="driver"></a>
## 🟩 NVIDIA driver

| Your card (Windows 11) | Install | If 1% lows drop or it causes problems |
|---|---|---|
| **RTX 50** | **621.47** | 617.42 |
| **RTX 40** | **621.47** | 617.42 |
| **RTX 30** | **621.47** | 617.42 |
| RTX 20 / GTX 16 | **621.47** | 617.42 |
| GTX 10 and older | **582.78** | |

*Checked 2026-12-22.* No driver is proven faster in CS2; both columns are above NVIDIA's security fix. One tester reports [lower 1% lows with 621.47](https://wccftech.com/nvidia-game-ready-driver-621-47-causes-18-percent-performance-drop-cpu-limited-scenes/) in other games. Run `.\Driver.ps1` to check yours. [Evidence →](docs/DRIVERS.md)

<a id="bench"></a>
## 📊 Before / after benchmarks

| Card | Change | Before | After | Who measured |
|---|---|---|---|---|
| RTX 3060 | Reflex off → on (delay) | 16 ms | **11 ms** | NVIDIA, 2023 |
| RTX 4070 | Reflex off → on (delay) | 10 ms | **8 ms** | NVIDIA, 2023 |
| RTX 5070 | Driver hotfix (1% low) | 297.1 FPS | **331.6 FPS** | one tester, 2025 |
| RX 9070 XT | Anti-Lag 2 off → on (average) | 906.9 FPS | 871.9 FPS | 9Erza, 2026 |

⚠️ These are **not** results of this tool. It has not been benchmarked yet. [All data →](docs/BENCHMARKS.md)

<details>
<summary>🧪 Measure your own PC</summary>

1. Subscribe to the workshop map [CS2 FPS Benchmark Dust2](https://steamcommunity.com/sharedfiles/filedetails/?id=3240880604) and start it.
2. Open an administrator PowerShell in the project folder:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps           # 5 runs of 60 seconds
.\Optimize.ps1 -Profile Aggressive        # change one thing, then restart Windows
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after       # report with a verdict and a chart
```

The report says **faster**, **slower** or **no difference proven**, with the range the real difference lies in, and how small a change these runs could have shown. The same name again adds a round, nothing is overwritten. One round can be luck: undo, restart, and measure both sides again. [How it decides →](docs/BENCHMARKS.md#method)

Uses [Intel PresentMon](https://github.com/GameTechDev/PresentMon), downloaded once and checked against a fixed SHA-256. It reads Windows event tracing and does not touch the game process. FACEIT and Valve publish no statement about it, so measure on a local map, not in a match.
</details>

<a id="left-out"></a>
<details>
<summary>🧯 Popular tweaks left out on purpose</summary>

| Tweak | Why not |
|---|---|
| High performance power plan by default | One CS2 test: [no gain](https://github.com/9Erza/CS2-Optimization-Guide) (894.8 → 890.6 FPS). On a 7900X3D, 7950X3D, 9900X3D or 9950X3D it [can cost FPS](https://www.xda-developers.com/your-high-performance-power-plan-might-be-hurting-your-cpus-gaming-performance/). Menu option 8 refuses there, on laptops and on Modern Standby PCs |
| `bcdedit` timer tricks, HPET | [Microsoft: for debugging only](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/bcdedit--set). FACEIT has an [article](https://support.faceit.com/hc/en-us/articles/14605964372124-Performance-issues-with-AMD-CPUs) on slow AMD PCs where some tool had switched HPET on |
| Timer resolution tools | Since Windows 10 2004 a request [counts only for the program that makes it](https://learn.microsoft.com/en-us/windows/win32/api/timeapi/nf-timeapi-timebeginperiod) |
| Disabling the page file | [Can cause crashes](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/introduction-to-the-page-file) |
| Disabling SysMain | [Boot time barely changed](https://www.windowslatest.com/2026/10/26/everyone-says-disabling-sysmain-speeds-up-windows-11-so-i-benchmarked-it-on-two-pcs-k4l9/), one app opened slower |
| Disabling memory compression | [More disk writes, slightly more CPU](https://www.tweaktown.com/guides/11644/i-turned-off-memory-compression-on-my-pc-and-the-numbers-told-a-different-story/index.html) in one test |
| Disabling Memory Integrity | Weakens security, and FACEIT can ask for it. The cost is real: 2.9 % average and 5.2 % 1% low FPS in [one CS2 test](https://github.com/9Erza/CS2-Optimization-Guide) |
| Disabling the Compatibility Appraiser | Older versions of this tool did. Windows [may then stop offering its next version](https://www.winhelponline.com/blog/feature-update-not-offered-wu/). Undo or menu option 9 brings it back |
| Core affinity, "CPU 0 off" | [Same test](https://github.com/9Erza/CS2-Optimization-Guide): no gain once FACEIT Anti-Cheat runs (855.9 → 857.5 FPS) |
| Nagle and other TCP tweaks | CS2 matches run over UDP |
| MPO registry hacks | Undocumented, meant for flicker, no FPS evidence |
| RAM "cleaners" | No evidence |

</details>

<a id="undo"></a>
## ↩️ Undo

Open `Run.bat` and press **7**, then restart. Settings, tasks, startup choices and the power plan come back. What could not be put back is listed and stays in the backup for the next try. Removed apps do not come back: reinstall them from Microsoft Store.

<details>
<summary>❓ Questions</summary>

**Will I get banned?** The tool changes Windows settings only. It does not touch game files or memory.

**Where is the backup?** `%LOCALAPPDATA%\CS2Boost\state.json`, with the copy from one step earlier next to it. Backups of older versions still work.

**The prompt asked for another account's password.** Then the tool stops, because personal settings would go to that account. Sign in with an administrator account instead.

**An older version switched my power plan.** Versions before this one did that in both profiles. Undo or menu option 9 brings your old plan back.

**How do I update?** Run the install command again. If you cloned with Git: `git -C CS2-Windows-Boost pull`

</details>

---

**Status:** backup, restore, statistics, driver and report logic have automated tests (`Invoke-Pester .\tests`). On every change GitHub also applies both profiles, the power plan switch and the extras on a throwaway Windows Server machine, restores them, undoes a backup in the format of the first release and checks that nothing is left behind. A gaming PC and the FPS capture have not been tried yet, so please report problems.

Use at your own risk. Not affiliated with Valve, NVIDIA or FACEIT. [MIT license](LICENSE).
