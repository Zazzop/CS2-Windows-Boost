# CS2 Windows Boost

**English** · [Türkçe](README.tr.md)

Cuts background services, processes and RAM use on Windows 10/11 for Counter-Strike 2.
**FACEIT friendly, reversible, no downloads of "magic" tools.**

- Never touches Memory Integrity, VBS, Secure Boot, TPM, IOMMU, Defender, firewall or Windows Update (a test enforces it)
- Every registry value is backed up first; one command restores it
- Preview mode shows each change before you make it
- Plain PowerShell you can read; nothing is injected into the game

> **Honest expectation:** I found no controlled test showing that disabling services raises CS2 FPS. This frees RAM and removes background activity, which matters most on 8 to 16 GB PCs. The big FPS levers are the [video settings](#cs2-settings). Measure your own result with [`Measure.ps1`](#prove-it-on-your-pc).

## Install with one command

With [Git](https://git-scm.com/download/win) installed, open **PowerShell** and paste:

```powershell
git clone https://github.com/Zazzop/CS2-Windows-Boost; .\CS2-Windows-Boost\Run.bat
```

It downloads the project into the current folder and opens the menu with an administrator prompt. Nothing changes until you pick an option. To update later: `git -C CS2-Windows-Boost pull`.

## How to run without Git

1. **Code → Download ZIP**
2. Right-click the ZIP → **Properties → Unblock**, then extract
3. Double-click **`Run.bat`** and accept the administrator prompt
4. Choose **1** (preview), then **2** (Safe) or **4** (Aggressive)
5. Restart Windows

Sign in with an administrator account. If the prompt asks for a *different* account's password, per-user settings go to that account instead of yours.

From PowerShell (administrator):

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Optimize.ps1 -Profile Safe -DryRun     # preview only
.\Optimize.ps1 -Profile Aggressive       # apply
.\Optimize.ps1 -Startup                  # pick startup programs to disable
.\Optimize.ps1 -RemoveBloat              # remove preinstalled apps (asks first)
.\Optimize.ps1 -Restore                  # undo
```

## Profiles

| | Safe | Aggressive (includes Safe) |
|---|---|---|
| Telemetry, maps and retail demo services | off | off |
| Game Bar recording, ads, promoted apps, Widgets / News | off | off |
| Mouse acceleration | off | off |
| High performance power plan (desktops only) | yes | yes |
| Xbox services | | off, **breaks Game Pass** |
| Print spooler, fax | | off, **breaks printing** |
| Search indexing, location, phone, media sharing | | off |
| Store apps in background, Recall, Copilot sidebar, visual effects | | off |

The full list, with what each item costs you, is in [`src/tweaks.psd1`](src/tweaks.psd1). Delete a line to skip it.

Removed Store apps are the one thing `-Restore` cannot bring back; reinstall them from Microsoft Store. Startup choices and registry changes are restored. The backup is in `%LOCALAPPDATA%\CS2Boost\state.json`.

## Before each match: `GameSession.bat`

The most direct way to free RAM. It lists running background apps (OneDrive, Teams, Spotify, other game launchers and so on), asks, closes them, starts CS2 and reopens them when you quit. Browsers and Discord are left alone; edit `SessionProcesses` in `src/tweaks.psd1`. Do **not** run it as administrator.

## CS2 settings

**Launch option:** `+exec autoexec` and copy [`cs2/autoexec.cfg`](cs2/autoexec.cfg) to `...\Counter-Strike Global Offensive\game\csgo\cfg\`.
Skip `-tickrate`, `-threads` and `-allow_third_party_software` (the last one leaves Trusted Mode).

**Video:**

| Setting | Suggestion | Reported cost of the higher option |
|---|---|---|
| Global shadow quality | Low / Medium | Very High: −22.5 % average FPS |
| MSAA | CMAA2 or 2x | 4x: −12.2 %, 8x: −17.9 % |
| Ambient occlusion | Disabled | Medium/High: about −5 % |
| Shader detail | Low | High: about −5 % |
| HDR | Performance | Quality: −2.7 % |
| NVIDIA Reflex | Enabled | lower input latency |

Figures are from [ThourCS2's 2025 test](https://x.com/ThourCS2/status/1959911437918216201) (Dust2 benchmark, 1280x960, hardware not confirmed; read through search summaries, not verified against the original post). Shadows also affect what you can see, so do not go lower than you can play with.

**G-Sync monitor:** G-Sync on, V-Sync **on in the NVIDIA settings** (off in game), Reflex on.
**No VRR:** V-Sync off, Reflex on.
**NVIDIA profile for cs2.exe:** Low Latency Mode off (Reflex replaces it), Texture filtering quality "High performance", Threaded optimization auto.

## NVIDIA driver

| GPU (Windows 11) | Driver (2026-12-08) | Fallback |
|---|---|---|
| **RTX 50** | **621.47** | 617.42 |
| **RTX 40** | **621.47** | 617.42 |
| **RTX 30** | **621.47** | 617.42 |
| RTX 20 / GTX 16 | **621.47** | 617.42 |
| GTX 10 and older | **582.78** | |

No driver is proven faster in CS2; this choice is about security and support. Evidence, the one benchmark that exists and why old "golden" drivers are a bad idea: **[docs/DRIVERS.md](docs/DRIVERS.md)**. Run `.\Driver.ps1` to check yours.

## Before / after benchmarks

| GPU | Change | Before | After | Source |
|---|---|---|---|---|
| RTX 3060 | Reflex off → on, latency | 16 ms | 11 ms | NVIDIA's own data, 2023 |
| RTX 4070 | Reflex off → on, latency | 10 ms | 8 ms | NVIDIA's own data, 2023 |
| RTX 5070 | Driver hotfix, 1% low | 297.1 FPS | 331.6 FPS | one tester, 2025 |

These are **not** results of this tool, which has not been benchmarked yet. Sources, RTX 30/40/50 reference runs and how to make your own report: **[docs/BENCHMARKS.md](docs/BENCHMARKS.md)**.

## What other tweaks measure

From [9Erza's CS2 guide](https://github.com/9Erza/CS2-Optimization-Guide): Ryzen 7 7800X3D, **Radeon** RX 9070 XT, Windows 11, CS2, average / 1% low.

| Change | Result | Verdict |
|---|---|---|
| HAGS on vs off | 900.1 / 287.8 vs 893.6 / 285.3 | noise |
| Game Mode on vs off | 900.1 / 287.8 vs 894.4 / 284.7 | noise |
| High performance vs Balanced plan | 890.6 / 284.1 vs 894.8 / 285.1 | noise |
| Memory Integrity on vs off | 874.6 / 273.6 vs 900.1 / 287.8 | about 3–5 % cost |

This is a weak source: the same baseline run appears to be reused across several tables. This tool keeps Memory Integrity **on** regardless, for FACEIT and for security.

**Deliberately not included:** `bcdedit` timer tweaks ([Microsoft: debugging only](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/bcdedit--set)), disabling the page file ([risks crashes](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/introduction-to-the-page-file)), disabling SysMain ([mixed results](https://www.windowslatest.com/2026/10/26/everyone-says-disabling-sysmain-speeds-up-windows-11-so-i-benchmarked-it-on-two-pcs-k4l9/)), standby list cleaners, MPO and Nagle hacks.

## Prove it on your PC

Open an **administrator** PowerShell in this folder:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps      # CS2 open on an FPS benchmark workshop map
.\Optimize.ps1 -Profile Aggressive   # then restart Windows
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after
```

It records processes, services, RAM and the median of three CS2 captures (average, 1% and 0.1% low) using [Intel PresentMon](https://github.com/GameTechDev/PresentMon), downloaded once and checked against a pinned SHA-256. Without `-Fps` it records only the system numbers. Measure at the same moment after boot both times.

## Status

Backup, restore, frame statistics and driver logic have automated tests (`Invoke-Pester .\tests`). The FPS capture path of `Measure.ps1` has not yet been run against a live game, and the profiles have not been benchmarked end to end. Issues and your before/after results are welcome.

Use at your own risk. Not affiliated with Valve, NVIDIA or FACEIT. [MIT license](LICENSE).
