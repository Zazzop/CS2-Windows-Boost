# CS2 benchmarks: before and after

*Collected 2026-12-22.*

**This tool's own FPS gain has not been measured yet.** Below is what others have published, how much to trust it, and how to produce your own numbers.

## Published before / after results

### RTX 30 and 40: NVIDIA Reflex off → on (system latency)

NVIDIA's own figures, [relayed by Wccftech, April 2023](https://wccftech.com/nvidia-compares-geforce-rtx-4070-with-rtx-3060-gtx-1060-in-counter-strike-2-reflex-latency-benchmark/). Vendor data from before CS2 launched; CPU and settings are not stated.

| GPU | Reflex off | Reflex on | Change |
|---|---|---|---|
| RTX 3060 | 16 ms | 11 ms | −31 % |
| RTX 4070 | 10 ms | 8 ms | −20 % |

```mermaid
xychart-beta
    title "System latency in ms (lower is better)"
    x-axis ["3060 off", "3060 on", "4070 off", "4070 on"]
    y-axis "ms" 0 --> 20
    bar [16, 11, 10, 8]
```

### Reflex and Anti-Lag: what players and testers measured since

| Date | Who and what | Off | On | Trust |
|---|---|---|---|---|
| Jun 2023, beta | [Player](https://steamcommunity.com/app/730/discussions/0/3819662889082650572/), Core i9-9900K, RTX 3080, 240 fps camera, 9 shots each. Click to picture | 15.3 ms | 18.0 ms | The opposite result, but the difference is less than one camera frame (4.2 ms). With Boost: 20.8 ms |
| Oct 2024 | [Player](https://steamcommunity.com/workshop/filedetails/discussion/3240880604/4851030327581271338/?l=english), Ryzen 5 5600X, RTX 2060 Super, all low. FPS average / 1% low | 462.6 / 186.2 | 464.6 / 181.1 | One PC, one number each. No real difference |
| Jun 2025 | [Users, via GameGPU](https://en.gamegpu.com/news/zhelezo/reflex-v-cs2-vyzyvaet-padenie-proizvoditelnosti-i-nestabilnyj-fps). `-noreflex` with the FPS limit in the driver, against Reflex on, or the limit in the game. 1% low | 405.5 | 312 to 313 | Hardware not stated. Two things changed at once, so the driver limit may be the reason. Latency not measured |
| Apr 2026 | [9Erza](https://github.com/9Erza/CS2-Optimization-Guide), Ryzen 7 7800X3D, RX 9070 XT, AMD Anti-Lag 2. Average / 1% low | 906.9 / 284.0 | 871.9 / 282.1 | 3 runs each, no spread given. Costs 3.9 % average; latency not measured |
| Oct 2026 | [FPSHUB](https://www.fpshub.com/1116029/nvidia-reflex-vs-input-lag-in-esports-benchmarking-latency-in-fortnite-and-counter-strike-2/), RTX 5090, Reflex. Latency at 1080p / 1440p / 4K | 3.8 / 4.5 / 7.3 ms | 3.2 / 4.1 / 5.8 ms | Low: the parts list pairs an AMD processor with an Intel motherboard |

**What this means.** NVIDIA's own numbers and the newest outside test show lower latency with Reflex; one rough camera test from the beta shows the opposite. Whether Reflex costs 1% lows on the current CS2 is open: one report says so, one test sees no difference. I found **no measured latency for `-noreflex` plus Ultra Low Latency** in CS2, so nobody can tell you that this pair is faster, or slower. Your own PC can: see below.

### RTX 50: driver 581.29 → 581.94 hotfix

RTX 5070, Ryzen 7 9800X3D: average 780.4 → 794.5 FPS (+1.8 %), 1% low 297.1 → 331.6 (+11.6 %). One tester, and the hotfix repaired a Windows update regression. Details in [DRIVERS.md](DRIVERS.md).

## Reference runs by series (not before / after)

User-submitted results from HowManyFPS, read through search summaries and not verified. Settings are unknown, so **do not compare cards with this table**. Use it only as a rough sanity check.

| Series | GPU + CPU | Resolution | Average | 1% low | Source |
|---|---|---|---|---|---|
| RTX 30 | 3070 + i5-12600K | 1080p | 388 | 249 | [run](https://howmanyfps.com/benchmarks/counter-strike-2/69ea3a7bb22bb52577cbb865) |
| RTX 30 | 3070 + i5-12600K | 1080p | 386 | 199 | [run](https://howmanyfps.com/benchmarks/counter-strike-2/69ea4de6d233e12e5def8784) |
| RTX 30 | 3070 + i5-12600K | 1080p | 468 | 360 | [run](https://howmanyfps.com/benchmarks/counter-strike-2/69ea54b58a53b64569246194) |
| RTX 40 | 4060 + i5-13400F | 1080p | 333 | 300 | [run](https://howmanyfps.com/benchmarks/counter-strike-2/69de32b9577ed71890aaf254) |
| RTX 40 | 4060 + i5-12400F | 1080p | 390 | 226 | [run](https://howmanyfps.com/benchmarks/counter-strike-2/69de4c957379fbe7a552abb8) |
| RTX 40 | 4060 + i5-9400F | 1080p | 101 | 74 | [run](https://howmanyfps.com/benchmarks/counter-strike-2/69d953e12263087eb3ba9b28) |
| RTX 50 | 5060 + Core Ultra 7 265F | 1080p | 342 | 258 | [run](https://howmanyfps.com/benchmarks/counter-strike-2/69d6a5fac328c9d3e5f89357) |
| RTX 50 | 5070 + Ryzen 5 5600X | 1440p | 215 | 144 | [run](https://pl.howmanyfps.com/benchmarks/counter-strike-2/69d4dee6730a655f94fe7be5) |

The same RTX 4060 spans 101 to 390 FPS, and the same 3070 and CPU span 199 to 360 in 1% low. The only comparison that means something is your PC against itself.

<a id="method"></a>
## Make your own before / after

### Load

- Easiest: the workshop map [CS2 FPS Benchmark Dust2](https://steamcommunity.com/sharedfiles/filedetails/?id=3240880604), in the console `map_workshop 3240880604`. Players still posted results in December 2026. Without a Steam login the page shows a "removed / incompatible" notice; the map works.
- Also good: your own demo with `playdemo`. Both sides need the same demo and the same CS2 build, because demos break after updates.
- Not good: a live match. No two are alike.

### Steps

Administrator PowerShell in the project folder:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps
.\Optimize.ps1 -Profile Aggressive      # restart Windows afterwards
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after     # writes results\before-vs-after.md with a chart
```

1. Same map, resolution, launch options, driver and CS2 build on both sides. Change **one** thing.
2. Set `fps_max 0` in the main menu for the test. CS2 ignores the command while you are on a server. The report warns you if a limit was active.
3. Wait 5 minutes after Windows starts, then play the route once without measuring.
4. 5 runs of 60 seconds. Every run is stored in `results\before.json`.
5. To be sure: undo the change, restart, run `-Name before` again, apply it, restart, run `-Name after` again. The same name adds a round and overwrites nothing.
6. Curious about your own noise? Measure `before` and `before2` without changing anything, and compare those.

### How the verdict is made

- One **run** is one sample. The 40,000 frames inside a run are not 40,000 proofs: they all share the same start of Windows and the same route.
- The report compares the geometric means of both sides and gives a 95 % range for the true change (Welch's t interval on the logarithms, in the spirit of [Kalibera and Jones](https://ar5iv.labs.arxiv.org/html/2007.10899)). **Faster** or **slower** needs a range that lies completely on one side of zero, for average FPS or 1% low. Otherwise it says **no difference proven**.
- It also says how small a change your runs could have shown 4 times out of 5. With 5 runs a side that differ by about 1 % among themselves, that is 2 %; if they differ by 3 %, it is 6 %. No difference proven does not mean no difference.
- Two or more rounds have to point the same way. From 3 starts of Windows on both sides, each start counts as one sample instead of each run.
- Why so strict? In our own simulation with runs that vary by 2 % and **no** real change, "more than 3 % difference between one run each" was wrong 29 % of the time, this method with 5 runs 4 %. That holds within one start of Windows. When Windows is restarted between the sides, the start itself adds a difference: with 1 or 2 starts per side the simulation went wrong far more often, with 3 starts 2 to 3 %.

### What the numbers are

| Number | Meaning |
|---|---|
| Average FPS | All frames divided by the time |
| 1% low, 0.1% low | The 99th and 99.9th percentile of the frame times, shown as FPS. Tools that average the worst 1 % show lower numbers. 0.1% low jumps around a lot, so it never decides the verdict |
| Frame-time spread | Milliseconds between the 5th and 95th percentile. Smaller is more even |
| Software input latency | From the moment Windows sees a key or mouse event until the frame reaches the display (PresentMon `MsAllInputToPhotonLatency`). Shown only when every run has at least 200 samples. The mouse itself and the monitor are not in it. This is the number to look at for Reflex against `-noreflex` |

PresentMon reads Windows event tracing and does not touch the game process. FACEIT and Valve publish no statement about it: measure on a local map, not in a match. If nothing is recorded, `.\Measure.ps1 -Check` tells you whether PresentMon works on your PC.

## Community results

No results yet. Open an issue and paste your `before-vs-after.md`.
