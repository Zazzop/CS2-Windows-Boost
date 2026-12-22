<div align="center">

<img src="assets/banner.svg" alt="CS2 Windows Boost" width="100%">

<br><br>

![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=for-the-badge&labelColor=0d1117&logo=windows&logoColor=white)
![FACEIT](https://img.shields.io/badge/FACEIT-friendly-FF5500?style=for-the-badge&labelColor=0d1117)
![Undo](https://img.shields.io/badge/undo-1%20click-2EA44F?style=for-the-badge&labelColor=0d1117)
![License](https://img.shields.io/badge/license-MIT-30363d?style=for-the-badge&labelColor=0d1117)

[English](README.md) · **Türkçe**

| [🚀<br>Kurulum](#install) | [🧹<br>Neleri kapatır](#debloat) | [🎮<br>Oyun modu](#session) | [⚙️<br>CS2 ayarları](#cs2) | [🟩<br>NVIDIA](#driver) | [📊<br>Benchmark](#bench) | [↩️<br>Geri al](#undo) |
|:-:|:-:|:-:|:-:|:-:|:-:|:-:|

</div>

---

<a id="install"></a>
## 🚀 Kurulum

**Yol 1 · tek komut, Git gerekmez.** **PowerShell**'i aç (Başlat → `PowerShell` yaz) ve yapıştır:

```powershell
iwr https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/main.zip -UseBasicParsing -OutFile $env:TEMP\cs2boost.zip; Expand-Archive $env:TEMP\cs2boost.zip $env:USERPROFILE\CS2-Windows-Boost -Force; & "$env:USERPROFILE\CS2-Windows-Boost\CS2-Windows-Boost-main\Run.bat"
```

Projeyi `%USERPROFILE%\CS2-Windows-Boost` klasörüne indirir ve açar. Güncellemek için aynı satırı tekrar çalıştır.

**Yol 2 · tek tık.** [![ZIP indir](https://img.shields.io/badge/%E2%AC%87%EF%B8%8F-Download%20ZIP-FF5500?style=for-the-badge&labelColor=0d1117)](https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/main.zip)
Sonra ZIP'e sağ tıkla → **Özellikler** → **Engellemeyi kaldır** → klasöre çıkar → **`Run.bat`** dosyasına çift tıkla.

Yönetici izni sorulunca **Evet** de. Bir menü açılır, sen seçmeden hiçbir şey değişmez:

| Tuş | Ne olur |
|:-:|---|
| **1** veya **3** | 👀 Önizleme: neyin değişeceğini gösterir |
| **2** | 🟢 Safe: gereksizleri kapatır, eksikliğini hissetmezsin |
| **4** | 🔴 Aggressive: daha fazlasını kapatır, bazı Windows özellikleri çalışmaz |
| **7** | ↩️ Her şeyi geri getirir |
| **8** | ⚡ Yüksek performans güç planı, yalnız sen istersen ([neden varsayılan değil](#left-out)) |
| **9** | 🧽 Yalnız eski bir sürümün değiştirip bu sürümün artık değiştirmediklerini geri getirir |

Sonra **bilgisayarı yeniden başlat**.

<details>
<summary>🐙 Git varsa: clone ile kur</summary>

```powershell
git clone https://github.com/Zazzop/CS2-Windows-Boost; .\CS2-Windows-Boost\Run.bat
```

</details>

## 🛡️ Güvenliğin

| ✅ Hep açık kalır | |
|---|---|
| 🦠 Antivirüs (Defender) ve güvenlik duvarı | 🔄 Windows Update |
| 🔒 Secure Boot, TPM, VBS ve Memory Integrity | 🔊 Ses ve internet |
| ⚡ Güç planın olduğu gibi kalır | 🎮 CS2 ayarların olduğu gibi kalır |

[FACEIT](https://support.faceit.com/hc/en-us/articles/23117181142556-Windows-Security-Requirements-FAQ) Secure Boot ve TPM 2.0 ister, VBS ve IOMMU'yu dalga dalga zorunlu yapıyor. Memory Integrity'yi de [isteyebilir](https://support.faceit.com/hc/en-us/articles/8546882512284).

Bütün özgün değerler ilk değişiklikten önce kaydedilir. Geri alma, "Restored" demeden önce her değeri yeniden okur. Oyuna hiçbir şey enjekte edilmez.

<a id="debloat"></a>
## 🧹 Neleri kapatır

Açmak için satıra tıkla.

<details>
<summary>📢 <b>Reklamlar ve öneriler</b> · Safe</summary>

Kendi kendine kurulan uygulamalar, Başlat ve Ayarlar'daki öneriler, ipucu pencereleri, kilit ekranı ipuçları, Dosya Gezgini reklamları, "bilgisayarını kurmayı tamamla" ekranları.
</details>

<details>
<summary>🕵️ <b>Takip</b> · Safe</summary>

İsteğe bağlı tanılama verisi, reklam kimliği, etkinlik geçmişi, yazma ve el yazısı verisi toplama, geri bildirim pencereleri ve kullanım verisi toplayan 7 gizli arka plan görevi.
</details>

<details>
<summary>🔎 <b>Başlat aramasındaki web çöpü</b> · Safe</summary>

Bing sonuçları ve web önerileri. Kendi bilgisayarında arama çalışmaya devam eder.
</details>

<details>
<summary>🧠 <b>RAM yiyenler</b> · Safe</summary>

Widget'lar ve Haberler, kapattıktan sonra çalışmaya devam eden Edge, Game Bar arka plan kaydı.
Edge "kuruluşunuz tarafından yönetiliyor" yazar. Sebebi yalnızca bu iki ayardır.
</details>

<details>
<summary>🖱️ <b>Oyunda can sıkanlar</b> · Safe</summary>

Shift'e basılı tutunca ya da art arda basınca round ortasında çıkabilen Yapışkan Tuşlar / Filtre Tuşları pencereleri. Yapışkan Tuşlar'ı kullanıyorsan ya da bu ayarları kendin değiştirdiysen oldukları gibi kalır.
Masaüstünde fare ivmesi. CS2 nişan alırken fareyi doğrudan okur, orada fark hissetmezsin.
</details>

<details>
<summary>🔴 <b>Ek olarak, yalnız Aggressive'de</b> · seçmeden önce oku</summary>

| Kapatılan | Çalışmayacak olan |
|---|---|
| 📡 Telemetri servisi | İsteğe bağlı veri gönderimi. Microsoft'un adım adım dağıttığı [Secure Boot sertifika güncellemelerini](https://support.microsoft.com/en-us/help/5062713) geciktirebilir |
| 🎮 Xbox servisleri | **Game Pass** ve Xbox oyunları |
| 🖨️ Yazdırma | PDF'e yazdır dahil **tüm yazdırma** |
| 🔍 Arama dizini | Arama yavaşlar |
| 📍 Konum, telefon, SMS | Harita konumu, Cihazımı bul, PC'den mesaj |
| 📱 Arka planda Store uygulamaları | Bildirimleri |
| 🌐 Arka planda Chrome | Chrome tamamen kapanır ("yönetiliyor" yazar) |
| 🧪 Insider servisi | **Windows Insider** sürümleri |
| ✨ Animasyon ve saydamlık | Windows daha sade görünür |

</details>

<details>
<summary>🎛️ <b>Tek tek ekler, hiçbir profilde yok</b> · adıyla</summary>

| Ad | Ne yapar |
|---|---|
| `svc.WerSvc`, `bg.wer` | Çökme raporu yok. CS2'nin ya da sürücünün neden çöktüğünü bulmak zorlaşır |
| `ai.recall` | Recall kapalı. **Kayıtlı Recall görüntülerini siler**, geri alma onları getiremez |
| `svc.dmwappushservice` | Yönetilen bilgisayarlar için itme mesajları. Ev bilgisayarında boşta durur |
| `priv.consumer` | Tanıtılan uygulamalar yok. Windows buna yalnız Enterprise ve Education sürümlerinde uyar |

```powershell
.\Optimize.ps1 -Optional svc.WerSvc,bg.wer    # yönetici PowerShell, geri alma her zamanki gibi çalışır
```
</details>

<details>
<summary>🗑️ <b>Hazır gelen uygulamalar</b> · menüde 6, önce sorar</summary>

Haberler, Hava Durumu, Solitaire, Clipchamp, Haritalar, Skype, Kişiler, İpuçları, 3D Görüntüleyici, Cortana, Copilot, Dev Home ve diğerleri (toplam 20). Verileri silinir; geri istersen Microsoft Store'dan kur.
</details>

<details>
<summary>⏱️ <b>Windows ile açılan programlar</b> · menüde 5</summary>

Kayıt defterindeki ve iki Başlangıç klasöründeki programları gösterir, kapatılacakları sen seçersin. Teams ya da Telefon Bağlantısı gibi Store uygulamaları Windows Ayarları > Uygulamalar > Başlangıç bölümündedir.
</details>

Tüm ayarların tam listesi [`src/tweaks.psd1`](src/tweaks.psd1) dosyasında; `.\Optimize.ps1 -List` nedeni ve kaynağıyla gösterir. İstemediğin satırı aynı dosyadaki `Retired` listesine taşı, böylece geri alma onu tanımaya devam eder.

> 💡 **Ne beklemelisin:** bu araç bellek boşaltır ve arka plan işlerini durdurur; en çok 8–16 GB RAM'de hissedilir. Bu değişikliklerden herhangi birinin CS2'de FPS artırdığını gösteren bir test bulamadım. FPS için [CS2 ayarlarını](#cs2) değiştir.

<a id="session"></a>
## 🎮 Oyun modu: maçtan önce

**`GameSession.bat`** dosyasına çift tıkla (normal şekilde, yönetici olarak değil). OneDrive, Teams, Spotify, diğer oyun launcher'ları gibi arka plan uygulamalarını gösterir, sorar, kapatır, CS2'yi açar ve oyundan çıkınca geri açar. Tarayıcılara ve Discord'a dokunmaz, eşitleme uygulamalarını yükleme ortasında zorla kapatmaz.

<a id="cs2"></a>
## ⚙️ CS2 ayarları

| Ayar | Seç | Ortalama FPS kaybı |
|---|---|---|
| 🌑 Global Shadow Quality | Low / Medium | Medium %2, Very High %10-22 |
| 🪞 Multisampling (MSAA) | CMAA2 veya 2x | CMAA2 %1, 2x %4-10, 4x %6-12, 8x %12-18 |
| ✨ Particle Detail | Low | Medium %4, Very High %10 |
| 🧱 Model / Texture Detail | Low | Medium %3, High %5-9 |
| 🎨 Shader Detail, 🌫️ Ambient Occlusion | Low, Kapalı | her biri %1-2 |
| 🕴️ Dynamic Shadows | All | %1'in altında. Oyunun kendi açıklaması "Sun Only" seçeneğinin dezavantaj olabileceğini yazıyor |
| 🔆 Boost Player Contrast | Açık | ölçülen kayıp yok |
| ⚡ NVIDIA Reflex | Açık, ya da ölç | aşağıya bak |

İki testçi, ikisi de 1280x960: [9Erza, Nisan 2026](https://github.com/9Erza/CS2-Optimization-Guide) (Ryzen 7 7800X3D, RX 9070 XT, her ayar 3 koşu) ve [ThourCS2, Ağustos 2025](https://cybersport.metaratings.ru/news/thour-raskryl-vliyanie-nastroek-grafiki-na-proizvoditelnost-v-cs2-516027/) (Ryzen 7 9800X3D, RTX 5070). 9Erza en düşük değerle karşılaştırıyor, ThourCS2 neyle karşılaştırdığını yazmamış. 2026 testinde %1 low değerleri neredeyse hiç değişmedi: yalnız Trilinear doku filtrelemenin (%6,5) ve Very High parçacıkların (%4,5) kaybı gürültüden büyük. Daha yavaş bir ekran kartı daha çok kaybeder.

<details>
<summary>⚡ <b>Reflex mi, <code>-noreflex</code> mi?</b> Kanıtlar iki yönü de gösteriyor</summary>

- **Reflex lehine:** NVIDIA onunla daha düşük gecikme ölçtü, yeni bir bağımsız test de aynı yönde. Valve, G-Sync, V-Sync ve Reflex'i birlikte açmayı [öneriyor](https://steamdb.info/patchnotes/14836768).
- **`-noreflex` lehine:** [Haziran 2025 tarihli bir haber](https://en.gamegpu.com/news/zhelezo/reflex-v-cs2-vyzyvaet-padenie-proizvoditelnosti-i-nestabilnyj-fps), Reflex kapalıyken ve FPS sınırı sürücüden verilince çok daha iyi %1 low gösteriyor. Donanım yazılmamış, gecikme ölçülmemiş. 2023 betasından kaba bir kamera testi Reflex ile biraz daha fazla gecikme gördü.
- **Fark yok:** [bir oyuncunun testinde](https://steamcommunity.com/workshop/filedetails/discussion/3240880604/4851030327581271338/?l=english) (Ekim 2024) FPS iki durumda da aynı.
- `-noreflex` artı Ultra Low Latency'nin CS2'deki gecikmesini ölçen **kimseyi bulamadım**.

Reflex açıkken sürücüdeki Low Latency Mode [yok sayılır](https://www.nvidia.com/en-us/geforce/guides/system-latency-optimization-guide/). `-noreflex` kullanıyorsan onu On ya da Ultra yap. Sonra kendi bilgisayarında ikisini de ölç. [Bütün rakamlar](docs/BENCHMARKS.md). Bu araç ikisini de değiştirmez.

</details>

<details>
<summary>🖥️ Monitör, başlatma seçeneği ve NVIDIA App</summary>

- **G-Sync monitör, yırtılma yok:** G-Sync açık, V-Sync NVIDIA App'te açık (oyunda kapalı), Reflex açık. FPS sınırı kendiliğinden konur. Sınırsız FPS'e göre [biraz daha fazla gecikme](https://www.nvidia.com/en-us/geforce/guides/system-latency-optimization-guide/)
- **En düşük gecikme:** V-Sync kapalı ve `fps_max 0`. Görüntüde yırtılma olur
- **`fps_max` oyun açılırken ve ana menüde çalışır.** Sunucuya bağlıyken CS2 değişikliği [yok sayar](https://www.dust2.us/news/64709/ancient-visual-upgrades-night-time-maps-new-armory-skin-arrive-in-august-14th-cs2-update)
- **Başlatma seçeneği:** [`cs2/autoexec.cfg`](cs2/autoexec.cfg) dosyasını `...\Counter-Strike Global Offensive\game\csgo\cfg\` içine kopyaladıktan sonra `+exec autoexec`
- **Etkisi ya da kanıtı yok:** `-tickrate`, `-threads`, `-high`. **Kullanma:** `-allow_third_party_software` (güven puanını düşürebilir)
- **NVIDIA App > Graphics > Program Settings > Counter-Strike 2:** her şeyi varsayılanda bırak, Low Latency Mode yukarıdaki gibi. Eski Denetim Masası [Mayıs 2026'da emekli edildi](https://www.nvidia.com/en-us/geforce/news/007-first-light-geforce-game-ready-driver/); sende varsa çalışmaya devam eder

</details>

<a id="driver"></a>
## 🟩 NVIDIA sürücüsü

| Kartın (Windows 11) | Kur | %1 low düşerse ya da sorun çıkarırsa |
|---|---|---|
| **RTX 50** | **621.47** | 617.42 |
| **RTX 40** | **621.47** | 617.42 |
| **RTX 30** | **621.47** | 617.42 |
| RTX 20 / GTX 16 | **621.47** | 617.42 |
| GTX 10 ve öncesi | **582.78** | |

*Kontrol tarihi 2026-12-22.* CS2'de daha hızlı olduğu kanıtlanmış bir sürücü yok; iki sütun da NVIDIA'nın güvenlik düzeltmesini içerir. Bir testçi başka oyunlarda [621.47 ile daha düşük %1 low](https://wccftech.com/nvidia-game-ready-driver-621-47-causes-18-percent-performance-drop-cpu-limited-scenes/) bildiriyor. Seninkini görmek için `.\Driver.ps1`. [Kanıtlar →](docs/DRIVERS.md)

<a id="bench"></a>
## 📊 Before / after benchmarkları

| Kart | Değişiklik | Önce | Sonra | Kim ölçtü |
|---|---|---|---|---|
| RTX 3060 | Reflex kapalı → açık (gecikme) | 16 ms | **11 ms** | NVIDIA, 2023 |
| RTX 4070 | Reflex kapalı → açık (gecikme) | 10 ms | **8 ms** | NVIDIA, 2023 |
| RTX 5070 | Sürücü hotfix'i (%1 low) | 297.1 FPS | **331.6 FPS** | tek testçi, 2025 |
| RX 9070 XT | Anti-Lag 2 kapalı → açık (ortalama) | 906.9 FPS | 871.9 FPS | 9Erza, 2026 |

⚠️ Bunlar **bu aracın sonuçları değil**. Araç henüz benchmark edilmedi. [Tüm veriler →](docs/BENCHMARKS.md)

<details>
<summary>🧪 Kendi bilgisayarında ölç</summary>

1. Atölye haritası [CS2 FPS Benchmark Dust2](https://steamcommunity.com/sharedfiles/filedetails/?id=3240880604) için abone ol ve haritayı başlat.
2. Proje klasöründe yönetici PowerShell aç:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps           # 60 saniyelik 5 koşu
.\Optimize.ps1 -Profile Aggressive        # tek bir şeyi değiştir, sonra Windows'u yeniden başlat
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after       # karar ve grafik içeren rapor
```

Rapor **Faster** (daha hızlı), **Slower** (daha yavaş) ya da **No difference proven** (fark kanıtlanmadı) der; gerçek farkın hangi aralıkta olduğunu ve bu koşuların en az ne kadar farkı gösterebileceğini yazar. Aynı adla tekrar ölçmek yeni bir tur ekler, hiçbir şeyin üzerine yazılmaz. Tek tur şans olabilir: geri al, yeniden başlat ve iki tarafı da tekrar ölç. [Nasıl karar verir →](docs/BENCHMARKS.md#method)

[Intel PresentMon](https://github.com/GameTechDev/PresentMon) kullanır; bir kez indirilir ve sabit SHA-256 değeriyle doğrulanır. Windows olay izlemesini okur, oyunun işlemine dokunmaz. FACEIT ve Valve bu program hakkında bir açıklama yayımlamıyor, bu yüzden maçta değil yerel haritada ölç.
</details>

<a id="left-out"></a>
<details>
<summary>🧯 Bilerek eklenmeyen popüler ayarlar</summary>

| Ayar | Neden yok |
|---|---|
| Varsayılan olarak Yüksek performans güç planı | Bir CS2 testi: [kazanç yok](https://github.com/9Erza/CS2-Optimization-Guide) (894.8 → 890.6 FPS). 7900X3D, 7950X3D, 9900X3D ve 9950X3D'de [FPS kaybettirebilir](https://www.xda-developers.com/your-high-performance-power-plan-might-be-hurting-your-cpus-gaming-performance/). Menüdeki 8 orada, dizüstülerde ve Modern Standby bilgisayarlarda reddeder |
| `bcdedit` timer hileleri, HPET | [Microsoft: yalnız hata ayıklama için](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/bcdedit--set). FACEIT'in, bir programın HPET'i açtığı yavaş AMD bilgisayarlar için [makalesi](https://support.faceit.com/hc/en-us/articles/14605964372124-Performance-issues-with-AMD-CPUs) var |
| Timer resolution araçları | Windows 10 2004'ten beri istek [yalnız isteyen program için geçerli](https://learn.microsoft.com/en-us/windows/win32/api/timeapi/nf-timeapi-timebeginperiod) |
| Sayfa dosyasını kapatmak | [Çökmeye yol açabilir](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/introduction-to-the-page-file) |
| SysMain'i kapatmak | [Açılış süresi neredeyse değişmedi](https://www.windowslatest.com/2026/10/26/everyone-says-disabling-sysmain-speeds-up-windows-11-so-i-benchmarked-it-on-two-pcs-k4l9/), bir uygulama daha yavaş açıldı |
| Bellek sıkıştırmayı kapatmak | Bir testte [daha çok disk yazma, biraz daha çok CPU](https://www.tweaktown.com/guides/11644/i-turned-off-memory-compression-on-my-pc-and-the-numbers-told-a-different-story/index.html) |
| Memory Integrity'yi kapatmak | Güvenliği zayıflatır ve FACEIT isteyebilir. Bedeli gerçek: [bir CS2 testinde](https://github.com/9Erza/CS2-Optimization-Guide) ortalama FPS'in %2,9'u, %1 low'un %5,2'si |
| Compatibility Appraiser'ı kapatmak | Bu aracın eski sürümleri kapatıyordu. Windows o zaman [yeni sürümünü önermeyebilir](https://www.winhelponline.com/blog/feature-update-not-offered-wu/). Geri alma ya da menüdeki 9 geri açar |
| Çekirdek seçimi, "CPU 0 kapalı" | [Aynı test](https://github.com/9Erza/CS2-Optimization-Guide): FACEIT Anti-Cheat çalışırken kazanç yok (855.9 → 857.5 FPS) |
| Nagle ve diğer TCP ayarları | CS2 maçları UDP kullanır |
| MPO kayıt defteri hileleri | Belgelenmemiş, titreme sorunu için, FPS kanıtı yok |
| RAM "temizleyiciler" | Kanıt yok |

</details>

<a id="undo"></a>
## ↩️ Geri al

`Run.bat` aç, **7**'ye bas, yeniden başlat. Ayarlar, görevler, açılış seçimleri ve güç planı geri gelir. Geri getirilemeyenler listelenir ve bir sonraki deneme için yedekte kalır. Kaldırılan uygulamalar gelmez: Microsoft Store'dan tekrar kur.

<details>
<summary>❓ Sorular</summary>

**Ban yer miyim?** Araç yalnızca Windows ayarlarını değiştirir. Oyun dosyalarına ve belleğine dokunmaz.

**Yedek nerede?** `%LOCALAPPDATA%\CS2Boost\state.json`, yanında bir adım önceki kopyası. Eski sürümlerin yedekleri de çalışır.

**İzin penceresi başka bir hesabın şifresini istedi.** O zaman araç durur, çünkü kişisel ayarlar o hesaba uygulanırdı. Yönetici hesabıyla oturum aç.

**Eski bir sürüm güç planımı değiştirdi.** Bundan önceki sürümler bunu iki profilde de yapıyordu. Geri alma ya da menüdeki 9 eski planını geri getirir.

**Nasıl güncellerim?** Kurulum komutunu yeniden çalıştır. Git ile kopyaladıysan: `git -C CS2-Windows-Boost pull`

</details>

---

**Durum:** yedekleme, geri alma, istatistik, sürücü ve rapor mantığı otomatik testli (`Invoke-Pester .\tests`). GitHub ayrıca her değişiklikte iki profili, güç planı seçeneğini ve ekleri tek kullanımlık bir Windows Server makinesinde uygular, geri alır, ilk sürümün biçimindeki bir yedeği geri yükler ve geride bir şey kalmadığını denetler. Oyun bilgisayarında kullanım ve FPS yakalama henüz denenmedi; sorun görürsen bildir.

Sorumluluk kullanıcıya aittir. Valve, NVIDIA veya FACEIT ile bağlantılı değildir. [MIT lisansı](LICENSE).
