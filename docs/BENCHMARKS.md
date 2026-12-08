# CS2 benchmarks: before and after

*Collected 2026-12-08.*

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

## Make your own before / after

Administrator PowerShell in the project folder:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps
.\Optimize.ps1 -Profile Aggressive      # restart Windows afterwards
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after     # writes results\before-vs-after.md with a chart
```

## Community results

No results yet. Open an issue and paste your `before-vs-after.md`.
