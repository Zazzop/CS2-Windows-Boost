<div align="center">

<img src="assets/banner.svg" alt="CS2 Windows Boost" width="100%">

<br><br>

![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=for-the-badge&labelColor=0d1117&logo=windows&logoColor=white)
![FACEIT](https://img.shields.io/badge/FACEIT-friendly-FF5500?style=for-the-badge&labelColor=0d1117)
![Undo](https://img.shields.io/badge/undo-1%20click-2EA44F?style=for-the-badge&labelColor=0d1117)
![License](https://img.shields.io/badge/license-MIT-30363d?style=for-the-badge&labelColor=0d1117)

[English](README.md) · **Türkçe**

| [🖱️<br>GUI](#gui) | [🔥<br>Extreme](#extreme) | [🚀<br>Kurulum](#install) | [🧹<br>Neleri kapatır](#debloat) | [🎮<br>Oyun modu](#session) | [⚙️<br>CS2 ayarları](#cs2) | [🟩<br>NVIDIA](#driver) | [📊<br>Benchmark](#bench) | [↩️<br>Geri al](#undo) |
|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|

</div>

---

<a id="gui"></a>
## 🖱️ GUI sürümü

Bu `gui` dalı: her şey tek ve basit bir pencerede. Komut yazmak, menü yok.

<p align="center"><img src="assets/gui-tr.png" alt="CS2 Windows Boost penceresi" width="720"></p>

1. [Kurulum komutunu](#install) yapıştır ya da **`GUI.bat`** dosyasına çift tıkla, **Evet** de
2. **Safe**, **Aggressive** veya **Extreme** kartına tıkla
3. Neyin değişeceğini görmek için **Önizle**, sonra **Uygula**; sorduğunda yeniden başlat

Üstteki kart FACEIT'in istediklerini (Secure Boot, TPM, Memory Integrity) ve CS2, FACEIT, TeamSpeak servislerinin sağlıklı olup olmadığını gösterir: yeşil iyi, kırmızı ilgilenmen gereken bir şey. **Her şeyi geri al** hepsini eski haline getirir. Pencere Windows dilini takip eder (Türkçe veya İngilizce).

<a id="extreme"></a>
## 🔥 Bu sürümde farklı olan

**Extreme** seviyesi **yalnızca oyun için kullanılan** bilgisayarlar içindir. İş veya okul bilgisayarında kullanma. Daha sakin sürüm [`main`](https://github.com/Zazzop/CS2-Windows-Boost/tree/main) dalında.

Menüde **9**, Aggressive'deki her şeye ek olarak aşağıdakileri uygular ve önce `EXTREME` yazmanı ister. Antivirüs, Windows Update, Memory Integrity ve Secure Boot **yine açık kalır**.

### 🧊 LTSC modu

Extreme artık Windows'u **LTSC** kurulumuna yakın bir hale getiriyor: 161 ayar ve 22 arka plan görevi. Tanılama, sorun gidericiler, Telefon Bağlantısı, eşitleme, hotspot, Miracast ve daha fazlası kapanır; servisler daha az `svchost` process'inde toplanır.

| ✅ Çalışmaya devam etmesi garanti | Neden |
|---|---|
| 🎮 Steam ve CS2 (VAC) | `Steam Client Service`'e hiç dokunulmaz |
| 🛡️ FACEIT | `FACEITService`, VBS (`HvHost`), Secure Boot, TPM ve güncellemeler açık kalır |
| 🎧 TeamSpeak | İki Windows ses servisi de açık kalır |

Bu servisler korumalı bir listede ve bir test bunu denetliyor. Bu araç, başka bir araç ya da sen bunlardan birini kapatırsan `.\Optimize.ps1 -Status` uyarır.

### ⚡ Input lag ve performans

| Değişiklik | Ne kadar eminiz? |
|---|---|
| 🔌 USB ve PCIe güç tasarrufu kapalı, işlemci tam hızda (yeni güç planı, yalnız prize takılıyken) | ✅ Gerçek ayarlar; CS2'de gecikme ölçümü yok. Daha fazla ısı ve fan sesi |
| 🐢 Windows güç kısıtlaması kapalı | ✅ Gerçek ayar; CS2 ölçümü yok |
| 🎮 CS2 güçlü ekran kartına sabitlenir (çift kartlı laptoplar) | ✅ Yalnız CS2 zayıf kartta çalışıyorsa işe yarar |
| 🕹️ Game Mode açık | ➖ Ölçülen fark gürültü düzeyinde |
| 🎚️ Ön plan önceliği, multimedya ve ağ kısıtlaması | ❔ Kanıtlanmamış, ayar rehberlerinde popüler |
| 🖱️ NVIDIA Reflex (oyun içinden aç) | ✅ Rakamı olan tek madde: RTX 3060'ta 16 → 11 ms (NVIDIA verisi) |

<details>
<summary>🔴 <b>Çalışmayacak olanlar</b> · mutlaka oku</summary>

| Kapatılan | Kaybettiğin |
|---|---|
| 🖥️ Uzak Masaüstü | Bu bilgisayara uzaktan bağlanılamaz |
| 📁 Dosya ve yazıcı paylaşımı | Diğer bilgisayarlar paylaşılan klasörlerini açamaz |
| 📡 Ağ keşfi, yansıtma, hotspot | Diğer cihazları görme, TV'ye yansıtma, internet paylaşma |
| ☁️ OneDrive eşitlemesi | Dosyalar eşitlenmez |
| 📋 Yakınla paylaşım, cihazlar arası pano | Telefon ve PC arası aktarım |
| 💡 Sensörler | Laptopta otomatik parlaklık ve ekran döndürme |
| 🪪 Akıllı kart, 🖨️ tarayıcı, 👪 aile denetimi | Bu özellikler |
| 🩺 Sorun gidericiler ve tanılama | Windows "Sorun gider" sayfaları |
| 👆 Windows Hello biyometrik | Parmak izi ve yüz ile giriş (PIN çalışır) |
| 📺 Miracast, Wi-Fi Direct, Mobil Hotspot | Bu özellikler |
| 📨 Posta / Takvim / Kişiler eşitlemesi | Bu uygulamalar |
| 🌐 IPv6 tünelleri (Teredo) | Bazı VPN'ler ve eski Xbox ağ özellikleri |
| 🛠️ Uzaktan yönetim (WinRM, uzak kayıt defteri, iş etki alanına giriş) | Bu bilgisayarı başka bir bilgisayardan yönetme |
| 💾 Dosya Geçmişi, Windows Yedekleme, sistem görüntüsü | Dahili yedekler (dosyaları elle kopyala ya da başka araç kullan) |
| 📋 Pano geçmişi (Win+V) | Eski kopyalar; Ctrl+C / Ctrl+V çalışır |
| 🔒 Dinamik Kilit, WebDAV ve iSCSI sürücüleri, Ağ Haritası | Bu özellikler |

</details>

<details>
<summary>🗑️ <b>Bloatware temizliği</b> · menüde 6 ve 10</summary>

Menüde **6**, aralarında Teams, Outlook, Telefon Bağlantısı, Medya Oynatıcı, Widget'lar, Xbox uygulamaları (Game Pass bozulur), Candy Crush, TikTok ve Netflix bulunan 54 hazır uygulamayı tarar. Bulduklarını listeler ve sorar. Store, güvenlik uygulaması, sürücü panelleri ve oyun bileşenleri korunur.

Menüde **10** OneDrive'ı kaldırır. Masaüstü, Belgeler veya Resimler klasörlerin OneDrive içindeyse bunu reddeder.

Kaldırılan uygulamalar ve OneDrive menü 7 ile geri **gelmez**.
</details>

> ⚠️ Gerçek bir bilgisayarda uçtan uca henüz denenmedi. Önce yedek bir PC'de veya sanal makinede dene. Geri almak için **bu sürümün** menüsünde **7**.

<a id="install"></a>
## 🚀 Kurulum

**Yol 1 · tek komut, Git gerekmez.** **PowerShell**'i aç (Başlat → `PowerShell` yaz) ve yapıştır:

```powershell
iwr https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/gui.zip -UseBasicParsing -OutFile $env:TEMP\cs2boost.zip; Expand-Archive $env:TEMP\cs2boost.zip $env:USERPROFILE\CS2-Boost-GUI -Force; & "$env:USERPROFILE\CS2-Boost-GUI\CS2-Windows-Boost-gui\GUI.bat"
```

Projeyi `%USERPROFILE%\CS2-Boost-GUI` klasörüne indirir ve açar. Güncellemek için aynı satırı tekrar çalıştır.

**Yol 2 · tek tık.** [![ZIP indir](https://img.shields.io/badge/%E2%AC%87%EF%B8%8F-Download%20ZIP-FF5500?style=for-the-badge&labelColor=0d1117)](https://github.com/Zazzop/CS2-Windows-Boost/archive/refs/heads/gui.zip)
Sonra ZIP'e sağ tıkla → **Özellikler** → **Engellemeyi kaldır** → klasöre çıkar → **`GUI.bat`** dosyasına çift tıkla.

Yönetici izni sorulunca **Evet** de, yukarıdaki pencere açılır. Yazıyla çalışmayı mı seversin? `Run.bat` eski menüyü açmaya devam eder; sen seçmeden hiçbir şey değişmez:

| Tuş | Ne olur |
|:-:|---|
| **1** veya **3** | 👀 Önizleme: neyin değişeceğini gösterir |
| **2** | 🟢 Safe: gereksizleri kapatır, eksikliğini hissetmezsin |
| **4** | 🔴 Aggressive: daha fazlasını kapatır, bazı Windows özellikleri çalışmaz |
| **7** | ↩️ Her şeyi geri getirir |
| **8** / **9** | 🔥 **Extreme** önizleme / uygulama |
| **10** | ☁️ OneDrive'ı kaldırır |

Sonra **bilgisayarı yeniden başlat**.

<details>
<summary>🐙 Git varsa: clone ile kur</summary>

```powershell
git clone -b gui https://github.com/Zazzop/CS2-Windows-Boost CS2-Boost-GUI; .\CS2-Boost-GUI\GUI.bat
```

</details>

## 🛡️ Güvenliğin

| ✅ Hep açık kalır | |
|---|---|
| 🦠 Antivirüs (Defender) ve güvenlik duvarı | 🔄 Windows Update |
| 🔒 Memory Integrity, Secure Boot, TPM (FACEIT bunları ister) | 🔊 Ses ve internet |

Her ayar değişmeden önce yedeklenir. Oyuna hiçbir şey enjekte edilmez.

<a id="debloat"></a>
## 🧹 Neleri kapatır

Açmak için satıra tıkla.

<details>
<summary>📢 <b>Reklamlar ve öneriler</b> · Safe</summary>

Kendi kendine kurulan uygulamalar, Başlat ve Ayarlar'daki öneriler, ipucu pencereleri, kilit ekranı ipuçları, Dosya Gezgini reklamları, "bilgisayarını kurmayı tamamla" ekranları.
</details>

<details>
<summary>🕵️ <b>Takip</b> · Safe</summary>

Telemetri servisi, reklam kimliği, etkinlik geçmişi, yazma ve el yazısı verisi toplama, geri bildirim pencereleri ve kullanım verisi toplayan 9 gizli arka plan görevi.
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

Fare ivmesi ve Shift'e basılı tutunca ya da art arda basınca round ortasında çıkabilen Yapışkan Tuşlar / Filtre Tuşları pencereleri.
</details>

<details>
<summary>🔴 <b>Ek olarak, yalnız Aggressive'de</b> · seçmeden önce oku</summary>

| Kapatılan | Çalışmayacak olan |
|---|---|
| 🎮 Xbox servisleri | **Game Pass** ve Xbox oyunları |
| 🖨️ Yazdırma | PDF'e yazdır dahil **tüm yazdırma** |
| 🔍 Arama dizini | Arama yavaşlar |
| 📍 Konum, telefon, SMS | Harita konumu, Cihazımı bul, PC'den mesaj |
| 📱 Arka planda Store uygulamaları | Bildirimleri |
| 🤖 Recall, Copilot paneli, Cortana | Bu asistanlar |
| 🌐 Arka planda Chrome | Chrome tamamen kapanır ("yönetiliyor" yazar) |
| 🧪 Insider servisi | **Windows Insider** sürümleri |
| 🐞 Hata raporlama | Microsoft'a çökme raporları |
| ✨ Animasyon ve saydamlık | Windows daha sade görünür |

</details>

<details>
<summary>🗑️ <b>Hazır gelen uygulamalar</b> · menüde 6, önce sorar</summary>

Haberler, Hava Durumu, Solitaire, Clipchamp, Haritalar, Skype, Kişiler, İpuçları, 3D Görüntüleyici, Cortana, Copilot, Dev Home ve diğerleri (toplam 20). Verileri silinir; geri istersen Microsoft Store'dan kur.
</details>

<details>
<summary>⏱️ <b>Windows ile açılan programlar</b> · menüde 5</summary>

Açılış listeni gösterir, kapatılacakları sen seçersin.
</details>

Tüm ayarların tam listesi [`src/tweaks.psd1`](src/tweaks.psd1) dosyasında. İstemediğin satırı sil.

> 💡 **Ne beklemelisin:** bu araç bellek boşaltır ve arka plan işlerini durdurur; en çok 8–16 GB RAM'de hissedilir. Servis kapatmanın FPS artırdığını gösteren kontrollü bir test bulamadım. FPS için [CS2 ayarlarını](#cs2) değiştir.

<a id="session"></a>
## 🎮 Oyun modu: maçtan önce

**`GameSession.bat`** dosyasına çift tıkla (normal şekilde, yönetici olarak değil). OneDrive, Teams, Spotify, diğer oyun launcher'ları gibi arka plan uygulamalarını gösterir, sorar, kapatır, CS2'yi açar ve oyundan çıkınca geri açar. Tarayıcılara ve Discord'a dokunmaz.

<a id="cs2"></a>
## ⚙️ CS2 ayarları

| Ayar | Seç | Neden |
|---|---|---|
| 🌑 Global Shadow Quality | Low / Medium | Very High yaklaşık %22 FPS götürür |
| 🪞 Multisampling (MSAA) | CMAA2 veya 2x | 4x yaklaşık %12, 8x yaklaşık %18 |
| 🌫️ Ambient Occlusion | Kapalı | yaklaşık %5 |
| 🎨 Shader Detail | Low | yaklaşık %5 |
| ⚡ NVIDIA Reflex | Açık | daha az giriş gecikmesi |

Rakamlar [ThourCS2, 2025](https://x.com/ThourCS2/status/1959911437918216201) testinden, arama özetlerinden okundu.

<details>
<summary>🖥️ Monitör, başlatma seçeneği ve NVIDIA paneli</summary>

- **G-Sync monitör:** G-Sync açık, V-Sync NVIDIA ayarlarında açık (oyunda kapalı), Reflex açık
- **G-Sync yoksa:** V-Sync kapalı, Reflex açık
- **Başlatma seçeneği:** [`cs2/autoexec.cfg`](cs2/autoexec.cfg) dosyasını `...\Counter-Strike Global Offensive\game\csgo\cfg\` içine kopyaladıktan sonra `+exec autoexec`
- **Kullanma:** `-tickrate`, `-threads`, `-allow_third_party_software`
- **cs2.exe için NVIDIA ayarları:** Low Latency Mode kapalı, Texture filtering "High performance", Threaded optimization otomatik

</details>

<a id="driver"></a>
## 🟩 NVIDIA sürücüsü

| Kartın (Windows 11) | Kur | Sorun çıkarırsa |
|---|---|---|
| **RTX 50** | **621.47** | 617.42 |
| **RTX 40** | **621.47** | 617.42 |
| **RTX 30** | **621.47** | 617.42 |
| RTX 20 / GTX 16 | **621.47** | 617.42 |
| GTX 10 ve öncesi | **582.78** | |

*Kontrol tarihi 2026-12-08.* CS2'de daha hızlı olduğu kanıtlanmış bir sürücü yok; bunlar güvenlik ve destek durumuna göre seçildi. Seninkini görmek için `.\Driver.ps1`. [Kanıtlar →](docs/DRIVERS.md)

<a id="bench"></a>
## 📊 Before / after benchmarkları

| Kart | Değişiklik | Önce | Sonra | Kim ölçtü |
|---|---|---|---|---|
| RTX 3060 | Reflex kapalı → açık (gecikme) | 16 ms | **11 ms** | NVIDIA, 2023 |
| RTX 4070 | Reflex kapalı → açık (gecikme) | 10 ms | **8 ms** | NVIDIA, 2023 |
| RTX 5070 | Sürücü hotfix'i (%1 low) | 297.1 FPS | **331.6 FPS** | tek testçi, 2025 |

⚠️ Bunlar **bu aracın sonuçları değil**. Araç henüz benchmark edilmedi. [Tüm veriler →](docs/BENCHMARKS.md)

<details>
<summary>🧪 Kendi bilgisayarında ölç (yönetici PowerShell, CS2 benchmark haritasında)</summary>

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Measure.ps1 -Name before -Fps
.\Optimize.ps1 -Profile Aggressive      # sonra Windows'u yeniden başlat
.\Measure.ps1 -Name after -Fps
.\Measure.ps1 -Compare before,after     # grafikli rapor
```

[Intel PresentMon](https://github.com/GameTechDev/PresentMon) kullanır; bir kez indirilir ve sabit SHA-256 değeriyle doğrulanır.
</details>

<details>
<summary>🧯 Bilerek eklenmeyen popüler ayarlar</summary>

| Ayar | Neden yok |
|---|---|
| `bcdedit` timer hileleri | [Microsoft: yalnız hata ayıklama için](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/bcdedit--set) |
| Sayfa dosyasını kapatmak | [Çökmeye yol açabilir](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/introduction-to-the-page-file) |
| SysMain'i kapatmak | [Karışık sonuç](https://www.windowslatest.com/2026/10/26/everyone-says-disabling-sysmain-speeds-up-windows-11-so-i-benchmarked-it-on-two-pcs-k4l9/) |
| Memory Integrity'yi kapatmak | FACEIT bozulur, güvenlik zayıflar |
| RAM "temizleyiciler", MPO ve Nagle hileleri | Sağlam kanıt yok |

</details>

<a id="undo"></a>
## ↩️ Geri al

`Run.bat` aç, **7**'ye bas, yeniden başlat. Ayarlar, görevler ve açılış seçimleri geri gelir. Kaldırılan uygulamalar gelmez: Microsoft Store'dan tekrar kur.

<details>
<summary>❓ Sorular</summary>

**Ban yer miyim?** Araç yalnızca Windows ayarlarını değiştirir. Oyun dosyalarına ve belleğine dokunmaz.

**Yedek nerede?** `%LOCALAPPDATA%\CS2Boost\state.json`

**İzin penceresi başka bir hesabın şifresini istedi.** O zaman kişisel ayarlar o hesaba uygulanır. Yönetici hesabıyla oturum aç.

**Nasıl güncellerim?** `git -C CS2-Boost-Extreme pull`

</details>

---

**Durum:** yedekleme, geri alma, istatistik, sürücü ve rapor mantığı otomatik testli (`Invoke-Pester .\tests`). Gerçek bir bilgisayarda profilin tamamını uygulama ve FPS yakalama henüz denenmedi; sorun görürsen bildir.

Sorumluluk kullanıcıya aittir. Valve, NVIDIA veya FACEIT ile bağlantılı değildir. [MIT lisansı](LICENSE).
