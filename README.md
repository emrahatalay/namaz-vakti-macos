# NamazVakti

macOS menü çubuğunda yaşayan, günlük namaz vakitlerini gösteren ve vakit yaklaştıkça sizi görsel olarak uyaran bir SwiftUI uygulaması. Vakit verileri [ezanvakti.emushaf.net](https://ezanvakti.emushaf.net) API'sinden (Diyanet verileri) alınır, yerel olarak önbelleğe alınır ve çevrimdışıyken de çalışır.

## Özellikler

- **Menü çubuğu simgesi** — Simgenin rengi, bir sonraki vakte kalan süreye göre yeşilden kırmızıya doğru kademeli olarak değişir. Simgeye tıklayınca günün tüm vakitlerini ve geri sayımı gösteren bir pencere açılır.
- **Yanıp sönme uyarısı** — Vakte 45 dakikadan az kaldığında simge yanıp sönmeye başlar; kalan süre azaldıkça yanıp sönme hızlanır (4 sn'lik döngüden 1 sn'ye). "Namazı kıldım" düğmesiyle o vakit için uyarı susturulur ve bir sonraki vakitte kendiliğinden yeniden devreye girer. Güneş → Öğle aralığında (kılınacak namaz olmadığı için) uyarı verilmez.
- **Bildirimler** — Her vakit için ayrı ayrı açılıp kapatılabilen yerel bildirimler, isteğe bağlı ses ve vakitten önce ayarlanabilir "vakit yaklaşıyor" hatırlatıcısı. Güneş bilgilendirme amaçlı olduğundan bildirimi varsayılan olarak kapalıdır.
- **Çevrimdışı çalışma** — API'den yaklaşık 1 aylık veri tek seferde çekilir ve SwiftData ile saklanır. Önbellekte 3 günden az veri kaldığında otomatik olarak yenilenir; geçmiş günler temizlenir.
- **Konum seçimi** — İlk açılışta ülke → şehir → ilçe seçilir ve kaydedilir; sonraki açılışlarda tekrar sorulmaz. Konum, Ayarlar'dan değiştirilebilir.
- **Ana pencere** — Menü çubuğundan bağımsız olarak günün vakitlerini, hicri/miladi tarihi ve bir sonraki vakte geri sayımı gösteren masaüstü penceresi.

## Ekran Bileşenleri

| Görünüm | Görev |
|---------|-------|
| `RootView` | Konum seçilmişse ana ekranı, seçilmemişse konum seçim akışını gösterir. |
| `PrayerTimesView` | Günün altı vakti, aktif vakit vurgusu ve geri sayım. |
| `NextPrayerCard` / `PrayerRowView` | Sıradaki vakit kartı ve vakit satırları. |
| `MenuBarLabelView` | Menü çubuğu simgesi (renk + yanıp sönme durumu). |
| `MenuBarContentView` | Menü çubuğu penceresinin içeriği. |
| `LocationPickerView` | Ülke → şehir → ilçe seçim akışı. |
| `SettingsView` | Bildirim, ses, hatırlatıcı ve yanıp sönme ayarları. |

## Mimari

Uygulama, MVVM üzerine kurulu ve `@Observable` tabanlı (Combine kullanılmaz, tüm asenkron işler `async/await` ile yürür). `NamazVaktiApp` bileşim kökü (composition root) olarak tüm servisleri kurar ve hem masaüstü penceresine hem menü çubuğu sahnesine **aynı** nesneleri enjekte eder; iki sahne tek bir doğruluk kaynağını paylaşır.

```
NamazVaktiApp (composition root)
├── URLSessionEzanVaktiService   → ezanvakti.emushaf.net HTTP istemcisi
├── PrayerTimesRepository        → SwiftData önbelleği + otomatik yenileme
├── LocationStore                → seçili konum (UserDefaults)
├── SettingsStore                → kullanıcı tercihleri (UserDefaults)
├── NotificationScheduler        → yerel bildirim planlama (UserNotifications)
└── PrayerTimesViewModel         → vakit hesapları, geri sayım, menü çubuğu simge durumu
```

### Katmanlar

- **Models** — `PrayerDay`: SwiftData modeli; bir ilçenin bir gününe ait ham "HH:mm" vakitleri ve hicri/miladi tarih dizgileri. `dayID` (`{ilçeID}-{yyyy-MM-dd}`) benzersizliğiyle upsert yapılabilir. `EzanVaktiDTO`: API yanıtlarının çözümlendiği DTO'lar (`Country`, `City`, `District`, `PrayerTimeDTO`).
- **Services** — `EzanVaktiService` protokolü ağ katmanını soyutlar (testlerde sahte servisle değiştirilebilir); `PrayerTimesRepository` önbelleği sahiplenir: toplu veri çekme, upsert, geçmiş günleri budama ve eşik altına düşünce otomatik doldurma.
- **Store** — `LocationStore` ve `SettingsStore`, UserDefaults destekli `@Observable` sınıflar. `SettingsStore`, planlayıcının store'a doğrudan bağımlı olmaması için `NotificationPreferences` adında değişmez bir anlık görüntü üretir.
- **ViewModels** — `PrayerTimesViewModel` zamana bağlı tüm değerleri (sıradaki vakit, ilerleme, kalan süre) parametre olarak verilen `now` üzerinden hesaplar; kendi zamanlayıcısını yalnızca menü çubuğu simgesi için tutar.
- **Support** — Tarih/saat biçimlendiricileri, yeşil→kırmızı renk enterpolasyonu, geri sayım yardımcıları ve önizleme desteği.

### Menü çubuğu simgesi: performans notları

`MenuBarExtra` etiketleri macOS'ta hassastır; bu projede iki zor kazanılmış kural uygulanır (ayrıntı için `MenuBarLabelView.swift` başlığına bakın):

1. Etikette `TimelineView` **kullanılmaz** — durum öğesi ana bilgisayarı `requestUpdate(after:)` çağrısını beklemeden çalıştırdığı için uygulama açılışta sonsuz güncelleme döngüsüne girer.
2. `NSImage` örnekleri renk adımı başına **önbelleğe alınır** (`MenuBarIconCache`), böylece SwiftUI değerlendirmeler arasında "değişiklik yok" görür.

Simge güncellemeleri, yalnızca simge gerçekten değiştiğinde yazan bir arka plan görev döngüsüyle (`PrayerTimesViewModel` içindeki ticker) sürülür: normalde dakikada bir renk adımı, yanıp sönme penceresi açıkken solma fazlarını adımlayacak kadar sık.

## Veri Akışı

1. İlk açılışta kullanıcı konum seçer; ilçe kimliği `LocationStore`'a kaydedilir.
2. `PrayerTimesRepository`, API'den ~1 aylık vakit listesini çeker ve SwiftData'ya upsert eder.
3. Her açılışta önbellek kontrol edilir; 3 günden az veri kaldıysa arka planda yenilenir, geçmiş günler silinir.
4. `PrayerTimesViewModel` önbellekteki günleri düzleştirip zaman sıralı işaretçi (marker) listesine çevirir; görünümler geri sayımı `TimelineView`'ın sağladığı `now` ile hesaplar.
5. Her önbellek yenilemesinde ve ayar değişikliğinde bekleyen bildirimler temizlenip en yakın 60 vakit yeniden planlanır (sistem sınırı 64'ün altında kalınır).

## API

Uygulama şu uç noktaları kullanır (`https://ezanvakti.emushaf.net`):

| Uç nokta | İçerik |
|----------|--------|
| `GET /ulkeler` | Ülke listesi |
| `GET /sehirler/{ülkeID}` | Şehir listesi |
| `GET /ilceler/{şehirID}` | İlçe listesi |
| `GET /vakitler/{ilçeID}` | ~1 aylık günlük vakit listesi |

## Gereksinimler ve Çalıştırma

- macOS 26.5+ (deployment target)
- Xcode 26+
- Harici bağımlılık yoktur; yalnızca sistem çerçeveleri kullanılır (SwiftUI, SwiftData, UserNotifications, AppKit).

```bash
git clone <repo-url>
open NamazVakti.xcodeproj
```

Xcode'da `NamazVakti` şemasını seçip çalıştırın (⌘R). İlk açılışta bildirim izni istenir ve konum seçim ekranı gösterilir.

## Proje Yapısı

```
NamazVakti/
├── NamazVaktiApp.swift          # Bileşim kökü; pencere + menü çubuğu sahneleri
├── Models/
│   ├── PrayerDay.swift          # SwiftData modeli (günlük vakit kaydı)
│   └── EzanVaktiDTO.swift       # API yanıt DTO'ları
├── Services/
│   ├── EzanVaktiService.swift   # HTTP istemcisi + protokol
│   └── PrayerTimesRepository.swift  # Önbellek ve yenileme mantığı
├── Store/
│   ├── LocationStore.swift      # Seçili konum kalıcılığı
│   └── SettingsStore.swift      # Kullanıcı tercihleri
├── ViewModels/
│   ├── PrayerTimesViewModel.swift
│   └── LocationSelectionViewModel.swift
├── Views/
│   ├── RootView.swift
│   ├── PrayerTimesView.swift
│   ├── LocationPickerView.swift
│   ├── SettingsView.swift
│   ├── MenuBarLabelView.swift   # Simge + renk/yanıp sönme önbelleği
│   ├── MenuBarContentView.swift
│   └── Components/
│       ├── NextPrayerCard.swift
│       └── PrayerRowView.swift
└── Support/
    ├── Prayer.swift             # Altı vakit tanımı (ad, SF Symbol, varsayılanlar)
    ├── Countdown.swift
    ├── Formatters.swift
    ├── Color+Interpolate.swift  # Yeşil → kırmızı aciliyet rengi
    ├── NotificationScheduler.swift
    └── PreviewSupport.swift
```

## Lisans

Bu proje kişisel kullanım için geliştirilmiştir.
