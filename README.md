# TemizMac

**TemizMac**, Mac'inizi bezle silerken veya ekranda bir şey izlerken klavye, medya/fonksiyon tuşları, Touch ID kilit tuşu, mouse tıklamaları ve touchpad (izleme dörtgeni) hareketlerini geçici olarak tamamen devre dışı bırakan yerel bir macOS uygulamasıdır.

Harici hiçbir kütüphane gerektirmez; doğrudan **Swift**, **SwiftUI**, **AppKit**, **CoreGraphics** ve **IOKit** kullanılarak geliştirilmiştir.

---

## Özellikler

- **Tam Donanım Giriş Kilidi**
  - Standart klavye tuşlarını, değiştirici tuşları (`⌘`, `⌥`, `⌃`, `⇧`, `fn`) ve sistem kısayollarını (`⌘+Tab`, `⌘+Space` vb.) engeller.
  - Üst sıradaki `F1`–`F12` fonksiyon/medya tuşlarını (parlaklık, Mission Control, Spotlight, Dikte, Odak, ses kontrolü) geçici olarak yakalar; temizlik sırasında ekran parlaklığı veya ses seviyesi değişmez.
  - Sağ üstteki **Touch ID / Kilit (`🔒`)** tuşunun hem kapasitif yüzey dokunuşunu hem de fiziksel basımını algılar ve temizlik esnasında ekranın yanlışlıkla kilitlenmesini önler.
  - Mouse sol/sağ/orta tuşlarını, imleç hareketini, kaydırmayı ve çoklu parmak touchpad hareketlerini tamamen dondurur.

- **3 Farklı Ekran ve Kilit Modu**
  1. **Klavye Haritası:** Simsiyah ekran üzerinde MacBook klavye ve touchpad yerleşimini gösterir. Bezle üzerinden geçtiğiniz her tuş ve **60 bölgeli (`10 × 6`)** gerçek `1:1` fiziksel koordinatlı touchpad ızgarası anlık olarak yeşil renkte işaretlenir.
  2. **Ekran Kontrol Işığı:** Ekran camındaki toz ve parmak izleri için **Simsiyah**, koyu lekeler ve çizikler için **Parlak Beyaz**, ölü piksel ve bulutlanma kontrolü için **Nötr Gri** tam ekran ışık sunar. Kilitliyken `Sol ⇧ + Sağ ⇧` tuşlarıyla renkler arasında geçiş yapılabilir.
  3. **Şeffaf Kilit (Kedi / Çocuk / Film Modu):** Ekranı karartmadan ve açık pencereleri/videoları kaydırmadan tüm klavye, mouse ve touchpad girişlerini **süresiz** olarak (siz çıkana kadar) kilitler. Başlatmadan önce istediğiniz uygulamayı veya tam ekran videoyu açabilmeniz için **5 sn / 10 sn / 15 sn / 30 sn** gecikmeli kilit sayacı sunar.

- **Yanlışlıkla Tetiklenmeyen Güvenli Çıkış**
  - Sadece **`ESC`** tuşuna tek başına **2 saniye** basılı tutarak,
  - Veya **`Sol ⌘ + Sağ ⌘`** (ya da **`⌃ + ⌥ + ⌘`**) tuşlarına birlikte **1.5 saniye** basılı tutarak istediğiniz an çıkabilirsiniz.
  - Bezle silerken komşu tuşlara da dokunulduğu için basılı tutma sayacı otomatik sıfırlanır ve yanlışlıkla çıkış yapılmaz.
  - İsteğe bağlı **1 dk / 2 dk / 5 dk / Süresiz** otomatik kilit açma zamanlayıcısı bulunur.

- **Ek Yardımcılar**
  - **Kamera & Port Kontrol Listesi:** FaceTime kamerası, Touch ID sensörü, MagSafe/USB-C portları ve hoparlör/menteşe temizliği için hızlı kontrol listesi.
  - **Temizlik Hatırlatıcısı:** Son temizlik tarihini kaydeder; 7, 14 veya 30 günlük periyot dolduğunda uygulama içinde ve üst menü çubuğundaki ikon üzerinde hatırlatma gösterir.
  - **Menü Çubuğu & Global Kısayol:** Üst menü çubuğundan (✨) veya her yerden **`⌃ + ⌥ + ⌘ + L`** kısayoluyla tek adımda başlatılabilir.

---

## Gereksinimler

- **macOS 13.0 (Ventura)** veya üzeri
- Xcode Command Line Tools (`xcode-select --install`)

---

## Kurulum ve Derleme

Depoyu klonlayıp derleme betiğini çalıştırmanız yeterlidir:

```bash
git clone https://github.com/ayberksekin0/TemizMac.git
cd TemizMac
chmod +x build.sh
./build.sh
```

Betik sırasıyla:
1. Uygulama ikonunu (`AppIcon.icns`) otomatik üretir,
2. Swift kaynak dosyalarını optimize edilmiş (`-O`) olarak derler,
3. Uygulama paketini (`TemizMac.app`) imzalar ve `~/Applications/TemizMac.app` dizinine kurar.

> Sadece `./build/TemizMac.app` altında derleyip kurulum adımını atlamak isterseniz `./build.sh --no-install` komutunu kullanabilirsiniz.

### Erişilebilirlik İzni
macOS güvenlik mimarisi gereği klavye ve izleme dörtgeni olaylarını filtreleyebilmek için tek seferlik **Erişilebilirlik (Accessibility)** izni gerekir:
1. Uygulamayı açın ve **"Ayarları Aç"** butonuna tıklayın.
2. **Sistem Ayarları > Gizlilik ve Güvenlik > Erişilebilirlik** listesinden **TemizMac** anahtarını etkinleştirin.

---

## Kısayollar

| Kısayol | İşlev |
| :--- | :--- |
| `⌃ + ⌥ + ⌘ + L` | Seçili kilit / temizlik modunu her yerden başlatır |
| `ESC` *(2 sn tek başına basılı tut)* | Kilidi açar ve temizlik modundan çıkar |
| `Sol ⌘ + Sağ ⌘` *(1.5 sn basılı tut)* | Kilidi açar ve temizlik modundan çıkar |
| `⌃ + ⌥ + ⌘` *(1.5 sn basılı tut)* | Harici klavyeler için alternatif çıkış kısayolu |
| `Sol ⇧ + Sağ ⇧` *(Ekran Kontrol Işığı modunda)* | Simsiyah → Parlak Beyaz → Nötr Gri ekran geçişi yapar |

---

## Proje Yapısı

```text
TemizMac/
├── Sources/
│   ├── AppMain.swift              # Uygulama döngüsü, menü çubuğu, global kısayol ve tam ekran pencere yönetimi
│   ├── InputBlocker.swift         # CGEventTap giriş kilidi, IOKit F1-F12/Touch ID yakalama ve NSTouch motoru
│   ├── MainWindowView.swift       # Ana kontrol penceresi arayüzü
│   └── CleaningOverlayView.swift  # Tam ekran temizlik haritası, ekran kontrol ışığı ve şeffaf kilit katmanı
├── Resources/
│   └── Info.plist                 # Uygulama paket yapılandırması
├── build.sh                       # İkon üretimi, derleme ve kurulum betiği
└── LICENSE                        # MIT Lisansı
```

---

## Lisans

Bu proje [MIT Lisansı](LICENSE) altında lisanslanmıştır.
