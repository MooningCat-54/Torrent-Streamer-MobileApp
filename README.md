# Torrent Streamer Mobile

[Torrent-Streamer-linux](https://github.com/MooningCat-54/Torrent-Streamer-linux) projesinin web arayüzünün (React) Flutter ile yazılmış mobil istemcisi. Uygulama tek başına çalışmaz; bu reponun **backend'ini (FastAPI + torrent motoru)** kullanır. Önce backend'i kurup çalıştırmanız gerekir, kurulum için o reponun README'sine bakın.

## Özellikler

- **Ana Sayfa / Keşfet / Ara:** Stremio eklentilerinin kataloglarını gezme ve arama
- **İçerik detayı:** Sezon/bölüm seçimi, kaynak listesi, altyazı seçimi, uygulama içi oynatma
- **İndirilenler:** Torrent'leri izleme, duraklatma, silme, oynatma
- **Kütüphane:** Sunucudaki indirilmiş video dosyalarını oynatma
- **Eklentiler:** Manifest URL ile Stremio eklentisi kurma ve kaldırma
- **Kaydedilenler:** İzleme listesi (telefonda saklanır)
- **TV Kumandası:** İçeriği TV'ye gönderme, oynat/duraklat/ileri-geri sarma (Socket.IO)

## Gereksinimler

- Flutter SDK (Dart 3.3+)
- Çalışan bir backend (yukarıdaki repo)
- Android emülatörü veya telefon

## Kurulum

```bash
flutter pub get
```

`lib/config.dart` içindeki sunucu adresini kendi ortamınıza göre değiştirin. Adresin sonuna `/api` eklemeyin.

```dart
static String baseUrl = 'http://10.0.2.2:8000';
```

| Ortam | Adres |
|---|---|
| Android Studio emülatörü | `http://10.0.2.2:8000` |
| iOS simülatörü | `http://localhost:8000` |
| Gerçek telefon (aynı Wi-Fi) | `http://<bilgisayarın-LAN-IP'si>:8000` |

Gerçek telefon kullanacaksanız backend'i `--host 0.0.0.0` ile başlatın ve güvenlik duvarında portu açın:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

### Android izinleri

`android/app/src/main/AndroidManifest.xml` dosyasına ekleyin (sunucu `http` olduğu için gerekli):

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<application android:usesCleartextTraffic="true" ...>
```

## Çalıştırma

```bash
flutter run
```

`baseUrl` değiştirdiğinizde hot reload yetmez, uygulamayı yeniden başlatın.

## Proje yapısı

```
lib/
  main.dart, app_router.dart   # giriş ve go_router rotaları
  config.dart, theme.dart      # sunucu adresi, renkler
  models.dart, navigation.dart
  services/                    # API ve indirme servisleri
  state/                       # kaydedilenler, uzaktan kumanda
  screens/                     # sayfalar
  widgets/                     # ortak bileşenler
```

## Notlar

- Eklentiler, torrent indirmeleri ve yerel kütüphane **sunucuda** tutulur; web ve mobil aynı veriyi görür.
- İndirilen dosyalar telefona değil, backend'in indirme klasörüne yazılır.
- Kaydedilenler yalnızca telefonda saklanır, web sürümüyle senkronize değildir.