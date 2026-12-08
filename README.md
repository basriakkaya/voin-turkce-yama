# VOIN Türkçe Yama

VOIN için Türkçe metinler ve Türkçe harf desteği sunan **resmî olmayan topluluk yaması**.

**[⬇ Türkçe yamayı indir](https://github.com/basriakkaya/voin-turkce-yama/releases/latest)** · [Hata bildir](https://github.com/basriakkaya/voin-turkce-yama/issues)

![VOIN Türkçe menü](docs/images/menu.png)

## Kurulum — 4 adım

1. **Oyunu kapat.** [İndirme sayfasından](https://github.com/basriakkaya/voin-turkce-yama/releases/latest) **VOIN-Turkce-Yama-v1.0.0.zip** dosyasını indir ve ZIP'in **tamamını bir klasöre çıkar**. GitHub'ın “Source code” arşivi yerine bu dosyayı kullan.
2. Steam kütüphanende **VOIN'e sağ tık → Yönet → Yerel dosyalara göz at**. Açılan oyun klasörünün yerini öğren. Alternatif yol: **Özellikler → Yüklü Dosyalar → Göz At**.
3. Çıkardığın yama klasöründeki **Kur.cmd** dosyasına çift tıkla. Açılan klasör seçiminde Steam'in gösterdiği **VOIN klasörünü seç**. “Kurulum tamamlandı” yazısını bekle.
4. Oyunu Steam'den aç. Dil seçiminde **İngilizce / Birleşik Krallık bayrağını** seç. Bu yama İngilizce dil yuvasında çalışır; bayrak aynı kalır, metinler Türkçe olur.

**Gerekenler:** Windows x64 ve kurulu VOIN **0.5.0.61 / Steam build 26765445**. ZIP indirildikten sonra kurulum çevrimdışı çalışır; Python, Rust veya ayrıca bir mod yöneticisi kurman gerekmez.

## Neler Türkçe?

Menüler, ayarlar, ekipman ve efsun açıklamaları, güçler, görevler ve oyun içi metinler için 1.303 metin kaydını kapsayan paket; 1.212 değiştirilmiş metin. Bazı özel adlar ve boş kayıtlar korunur. Türkçe **ç, ğ, ı, İ, ö, ş, ü** karakterleri için yazı tipi desteği bulunur. Seslendirme yaması değildir.

![Türkçe ekipman ve eşya açıklaması](docs/images/ekipman.png)

![Türkçe oyun ayarları](docs/images/ayarlar.png)

Görseller çalışan oyundan alınmıştır. Ana menü, ayarlar, envanter/ekipman, güçler ve duraklatma ekranlarında canlı kontroller yapıldı; 1280×720 ve 2560×1440 çözünürlüklerinde Türkçe harfler ve temsilî metin taşmaları kontrol edildi. Tüm geç oyun görevlerinin ve her eşya kombinasyonunun canlı testi yapılmış değildir.

## Kaldırma

Oyunu kapat → yama klasöründeki **Kaldir.cmd** dosyasını aç → aynı VOIN klasörünü seç. İngilizce metinler geri gelir. Karakter kaydına dokunulmaz.

Elle kaldırmak istersen, oyun klasöründe `VOIN/Content/Paks` içinden **yalnızca aşağıdaki üç yama dosyasını** kaldır:

```text
VOIN-Windows_99_TR_P.pak
VOIN-Windows_99_TR_P.utoc
VOIN-Windows_99_TR_P.ucas
```

`VOIN-Windows.pak`, diğer orijinal paketler ve kayıt dosyaları kaldırılmamalıdır.

## Sık karşılaşılan durumlar

- **Oyun hâlâ İngilizce:** Oyunu tamamen kapatıp aç ve Birleşik Krallık bayrağını seç. Üç yama dosyası birlikte gereklidir.
- **Sürüm doğrulaması başarısız:** Oyun güncellenmiş veya paket farklı olabilir. Kurucu bu durumda kurulumu durdurur. Uyumlu yeni yama sürümünü bekle; orijinal dosyaların üzerine yazma.
- **Yama zaten kurulu:** Dosyalar doğruysa tekrar kurmana gerek yoktur.
- **Eksik/çakışan yama:** Önce bu paketin kaldırma aracını kullan, sonra yeniden kur. Başka bir çeviriyle birlikte kullanımı test edilmedi.
- **Yazı hatası:** [Issues](https://github.com/basriakkaya/voin-turkce-yama/issues) üzerinden oyun sürümünü, hatalı metni ve mümkünse yalnızca oyun ekranını gösteren bir görüntüyü ilet. Kayıt dosyası, hesap bilgisi veya kişisel klasör yolu paylaşma.

## Dosyalara ne yapıyor?

Kurucu, desteklenen oyun paketini doğrular ve dört yazı tipini yerel kurulumdan salt okunur biçimde alır. Türkçe harf farklarını uygulayıp çeviri paketini bilgisayarında oluşturur; ardından yalnızca yukarıdaki üç yeni dosyayı ekler. Orijinal paketlerin üzerine yazmaz, karakter kaydı düzenlemez, oyun çalışırken kurulum yapmaz. Uyumsuz veya tanımadığı mevcut yama dosyalarının üzerine yazmayı reddeder.

Kaynak kodu ve kurulum betikleri bu depodadır. Oyun dosyalarının tamamı, orijinal yazı tipleri, kişisel kayıtlar ve sistem günlükleri dağıtılmaz. Kullanılan araçlar ve lisanslar: [Üçüncü taraf bildirimleri](THIRD_PARTY.md).

VOIN, görselleri ve ilgili markalar kendi hak sahiplerine aittir. Bu proje oyunun geliştiricisi veya yayıncısı tarafından hazırlanmış ya da onaylanmış resmî bir çeviri değildir. [Oyunun Steam sayfası](https://store.steampowered.com/app/2464530/VOIN/).
