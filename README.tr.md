# CS2 Windows Boost

[English](README.md) · **Türkçe**

Counter-Strike 2 için Windows 10/11'de arka plan servislerini, process'leri ve RAM kullanımını azaltır.
**FACEIT uyumlu, geri alınabilir, "sihirli" program indirmez.**

- Memory Integrity, VBS, Secure Boot, TPM, IOMMU, Defender, güvenlik duvarı ve Windows Update'e asla dokunmaz (bunu bir test denetler)
- Her kayıt defteri değeri önce yedeklenir, tek komutla geri döner
- Önizleme modu her değişikliği uygulamadan önce gösterir
- Okuyabileceğin düz PowerShell; oyuna hiçbir şey enjekte edilmez

> **Dürüst beklenti:** Servis kapatmanın CS2 FPS'ini artırdığını gösteren kontrollü bir test bulamadım. Bu araç RAM boşaltır ve arka plan etkinliğini azaltır; en çok 8–16 GB'lık bilgisayarlarda hissedilir. Asıl FPS farkını [görüntü ayarları](#cs2-ayarları) yaratır. Kendi sonucunu [`Measure.ps1`](#kendi-pcnde-kanıtla) ile ölç.

## Tek komutla kurulum

[Git](https://git-scm.com/download/win) kuruluyken **PowerShell** aç ve yapıştır:

```powershell
git clone https://github.com/Zazzop/CS2-Windows-Boost; .\CS2-Windows-Boost\Run.bat
```

Projeyi bulunduğun klasöre indirir ve yönetici izni isteyerek menüyü açar. Bir seçenek seçmeden hiçbir şey değişmez. Sonradan güncellemek için: `git -C CS2-Windows-Boost pull`.

## Git olmadan çalıştırma

1. **Code → Download ZIP**
2. ZIP'e sağ tıkla → **Özellikler → Engellemeyi kaldır**, sonra klasöre çıkar
3. **`Run.bat`** dosyasına çift tıkla, yönetici iznini onayla
4. Önce **1** (önizleme), sonra **2** (Safe) veya **4** (Aggressive)
5. Windows'u yeniden başlat

Yönetici hesabıyla oturum aç. İzin penceresi *başka* bir hesabın şifresini isterse, kullanıcıya özel ayarlar senin yerine o hesaba uygulanır.

PowerShell'den (yönetici):

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Optimize.ps1 -Profile Safe -DryRun     # sadece önizleme
.\Optimize.ps1 -Profile Aggressive       # uygula
.\Optimize.ps1 -Startup                  # kapatılacak açılış programlarını seç
.\Optimize.ps1 -RemoveBloat              # hazır gelen uygulamaları kaldır (önce sorar)
.\Optimize.ps1 -Restore                  # geri al
```

## Profiller

| | Safe | Aggressive (Safe dahil) |
|---|---|---|
| Telemetri, harita ve mağaza demo servisleri | kapalı | kapalı |
| Game Bar kaydı, reklamlar, önerilen uygulamalar, Widget'lar / Haberler | kapalı | kapalı |
| Fare ivmesi | kapalı | kapalı |
| Yüksek performans güç planı (yalnız masaüstü) | evet | evet |
| Xbox servisleri | | kapalı, **Game Pass bozulur** |
| Yazdırma biriktiricisi, faks | | kapalı, **yazdırma çalışmaz** |
| Arama dizini, konum, telefon, medya paylaşımı | | kapalı |
| Arka planda Store uygulamaları, Recall, Copilot paneli, görsel efektler | | kapalı |

Her maddenin neye mal olduğuyla tam liste: [`src/tweaks.psd1`](src/tweaks.psd1). İstemediğin satırı sil.

`-Restore` yalnızca kaldırılan Store uygulamalarını geri getiremez; onları Microsoft Store'dan tekrar kur. Açılış programı seçimleri ve kayıt defteri değişiklikleri geri alınır. Yedek: `%LOCALAPPDATA%\CS2Boost\state.json`.

## Her maçtan önce: `GameSession.bat`

RAM boşaltmanın en doğrudan yolu. Arka planda çalışan uygulamaları (OneDrive, Teams, Spotify, diğer oyun launcher'ları vb.) listeler, sorar, kapatır, CS2'yi açar ve oyundan çıkınca geri açar. Tarayıcılar ve Discord'a dokunmaz; listeyi `src/tweaks.psd1` içindeki `SessionProcesses` bölümünden düzenle. Yönetici olarak **çalıştırma**.

## CS2 ayarları

**Başlatma seçeneği:** `+exec autoexec`; [`cs2/autoexec.cfg`](cs2/autoexec.cfg) dosyasını `...\Counter-Strike Global Offensive\game\csgo\cfg\` içine kopyala.
`-tickrate`, `-threads` ve `-allow_third_party_software` kullanma (sonuncusu Trusted Mode'dan çıkarır).

**Görüntü:**

| Ayar | Öneri | Yüksek seçeneğin bildirilen maliyeti |
|---|---|---|
| Global Shadow Quality | Low / Medium | Very High: ortalama FPS −%22,5 |
| MSAA | CMAA2 veya 2x | 4x: −%12,2, 8x: −%17,9 |
| Ambient Occlusion | Disabled | Medium/High: yaklaşık −%5 |
| Shader Detail | Low | High: yaklaşık −%5 |
| HDR | Performance | Quality: −%2,7 |
| NVIDIA Reflex | Enabled | daha düşük giriş gecikmesi |

Rakamlar [ThourCS2'nin 2025 testinden](https://x.com/ThourCS2/status/1959911437918216201) (Dust2 benchmark, 1280x960, donanım teyit edilemedi; orijinal gönderiden değil arama özetlerinden okundu). Gölgeler görüşü de etkiler, oynayabileceğinden düşüğe inme.

**G-Sync monitör:** G-Sync açık, V-Sync **NVIDIA ayarlarında açık** (oyunda kapalı), Reflex açık.
**VRR yoksa:** V-Sync kapalı, Reflex açık.
**cs2.exe için NVIDIA profili:** Low Latency Mode kapalı (Reflex onun yerini alır), Texture filtering quality "High performance", Threaded optimization otomatik.

## NVIDIA sürücüsü

| Ekran kartı (Windows 11) | Sürücü (2026-12-08) | Sorun çıkarırsa |
|---|---|---|
| **RTX 50** | **621.47** | 617.42 |
| **RTX 40** | **621.47** | 617.42 |
| **RTX 30** | **621.47** | 617.42 |
| RTX 20 / GTX 16 | **621.47** | 617.42 |
| GTX 10 ve öncesi | **582.78** | |

CS2'de daha hızlı olduğu kanıtlanmış bir sürücü yok; bu seçim güvenlik ve destek durumuna dayanıyor. Kanıtlar, mevcut tek benchmark ve eski "efsane" sürücülerin neden kötü fikir olduğu: **[docs/DRIVERS.md](docs/DRIVERS.md)** (İngilizce). Seninkini kontrol etmek için `.\Driver.ps1`.

## Before / after benchmarkları

| Ekran kartı | Değişiklik | Önce | Sonra | Kaynak |
|---|---|---|---|---|
| RTX 3060 | Reflex kapalı → açık, gecikme | 16 ms | 11 ms | NVIDIA'nın kendi verisi, 2023 |
| RTX 4070 | Reflex kapalı → açık, gecikme | 10 ms | 8 ms | NVIDIA'nın kendi verisi, 2023 |
| RTX 5070 | Sürücü hotfix'i, %1 low | 297.1 FPS | 331.6 FPS | tek testçi, 2025 |

Bunlar **bu aracın sonuçları değil**; araç henüz benchmark edilmedi. Kaynaklar, RTX 30/40/50 referans ölçümleri ve kendi raporunu üretme: **[docs/BENCHMARKS.md](docs/BENCHMARKS.md)** (İngilizce).

## Diğer ayarlar ne ölçmüş

[9Erza'nın CS2 rehberinden](https://github.com/9Erza/CS2-Optimization-Guide): Ryzen 7 7800X3D, **Radeon** RX 9070 XT, Windows 11, CS2, ortalama / %1 low.

| Değişiklik | Sonuç | Yorum |
|---|---|---|
| HAGS açık / kapalı | 900.1 / 287.8 – 893.6 / 285.3 | gürültü |
| Game Mode açık / kapalı | 900.1 / 287.8 – 894.4 / 284.7 | gürültü |
| Yüksek performans / Dengeli plan | 890.6 / 284.1 – 894.8 / 285.1 | gürültü |
| Memory Integrity açık / kapalı | 874.6 / 273.6 – 900.1 / 287.8 | yaklaşık %3–5 maliyet |

Bu zayıf bir kaynak: aynı referans ölçümü birkaç tabloda tekrar kullanılmış görünüyor. Araç, FACEIT ve güvenlik için Memory Integrity'yi her durumda **açık** bırakır.

**Bilerek eklenmeyenler:** `bcdedit` timer ayarları ([Microsoft: yalnız hata ayıklama için](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/bcdedit--set)), sayfa dosyasını kapatmak ([çökme riski](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/introduction-to-the-page-file)), SysMain'i kapatmak ([karışık sonuç](https://www.windowslatest.com/2026/10/26/everyone-says-disabling-sysmain-speeds-up-windows-11-so-i-benchmarked-it-on-two-pcs-k4l9/)), standby list temizleyiciler, MPO ve Nagle hileleri.

## Kendi PC'nde kanıtla

Bu klasörde **yönetici** PowerShell aç:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps      # CS2 bir FPS benchmark workshop haritasında açık
.\Optimize.ps1 -Profile Aggressive   # sonra Windows'u yeniden başlat
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after
```

Process, servis, RAM ve üç CS2 ölçümünün medyanını (ortalama, %1 ve %0,1 low) kaydeder. Ölçüm için [Intel PresentMon](https://github.com/GameTechDev/PresentMon) bir kez indirilir ve sabit SHA-256 değeriyle doğrulanır. `-Fps` olmadan yalnız sistem değerlerini kaydeder. İki ölçümü de açılıştan aynı süre sonra yap.

## Durum

Yedekleme, geri alma, FPS istatistikleri ve sürücü mantığı otomatik testlidir (`Invoke-Pester .\tests`). `Measure.ps1`'in FPS yakalama kısmı henüz canlı oyunda çalıştırılmadı, profiller de uçtan uca benchmark edilmedi. Hata bildirimleri ve öncesi/sonrası sonuçların memnuniyetle karşılanır.

Sorumluluk kullanıcıya aittir. Valve, NVIDIA veya FACEIT ile bağlantılı değildir. [MIT lisansı](LICENSE).
