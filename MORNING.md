# Günaydın

## 1. Durum

12 aşamanın (0–11) hepsi bitti ve `overnight` dalında. Atlanan aşama yok. Taslak PR `island-design` dalına açık, birleştirilmedi.
Release derlemesi uyarısız, 62 test ve hook testi geçti. 2 dakikalık sakin ölçüm: CPU ortalaması %0,12, bellek 78,5 MB (RSS; sınır olan 80 MB'a yakın), Etkinlik Monitörü'nün saydığı footprint 19 MB. Release derlemesinde sahte veri yok.

## 2. Senin denemen gerekenler, sırayla

Önce açık olan eski Lately'yi kapat (gece başlamadan açılmıştı, dokunmadım), sonra yeniden derle.

1. **İlk açılış:** karşılama kartı bir kez görünmeli. Hover, tıklama ve ⌥Space'i dene.
2. **Settings:** panelden ve ⌘, ile aç. Pencere öne gelip etkin oluyor mu? Yeni bir kısayol kaydet, "Open Lately at login" düğmesini dene.
3. **Takvim:** panelde Allow'a bas. Sonraki etkinlik ve Join düğmesi doğru mu?
4. **Müzik:** şarkı çalarken panelde duraklat'a bas, Otomasyon iznini ver. Düğmeler ve kapak geliyor mu? Spotify ve Music için ayrı ayrı dene.
5. **Ses:** kaydırıcıyı sürükle, çıkış aygıtını değiştir.
6. **Raf:** Finder'dan dosya bırak, geri sürükle, AirDrop ile gönder.
7. **Claude Code:** `Integrations/README.md` adımlarıyla hook'u kur. `~/.claude` klasörüne dokunmadım.

İmza ad-hoc olduğu için yeni derlemeden sonra macOS izinleri yeniden sorabilir. Xcode'da kendi ekibini seçersen bu azalır.

## 3. Kararlar

- **Cam:** her yerde `.regular`. Panel etkin değilken açık zeminde kaybolduğu için ince bir çizgi eklendi.
- **Raf yalnızca bellekte:** yeniden açılışta dosyalara dokunmak izin penceresi açabilirdi.
- **Kısayol çakışması:** macOS bunu ancak iki uygulama da özel kullanım isterse bildiriyor. Lately yakalayabildiğini Settings'te söylüyor, başka uygulamaları susturmuyor.
- **Hover ile tam açılma** ayrı bir düğme değil, hover ayarının seçeneği. Klavyeyi diğer uygulamadan almıyor.
- **System ekranı** panelde değil; uyarıya tıklayınca veya menü çubuğundaki System Status ile açılıyor.

Tamamı `PROGRESS.md` içinde.

## 4. Emin olmadıklarım

- 2. bölümdeki her şey: izin, gerçek ses değişikliği ve gerçek sürükleme isteyen adımları çalıştırmadım.
- Gerçek çentikli ekran (yalnızca benzetim yapıldı) ve VoiceOver'ın sesli okuması.
- Lately açıldığında zaten çalan müzik, ilk değişikliğe kadar görünmez.
- Claude'a izin verdikten sonra ada, komut bitene kadar "needs you" der. Onay anı için hook yok.
- Gece bir test `~/Library/Application Support/Lately` içinde boş bir klasör oluşturdu. Nedenini düzelttim, klasörü sildim.

## 5. Görüntüler

- README için: `docs/`
- Bütün ekranlar, dört zeminde: `build/snapshots/` (git'e girmez)
