# Vadi Geçidi (Godot 4.7)

Üç bölümlük kaçış oyunu. Her bölümde 450 metrelik yolu geç, pisti 60 saniye savun ve helikopterle kaç.

1. **Vadi Geçidi:** arkandan fırtına gelir.
2. **Karlı Dağ:** helikopter dağa çakılır, arkandan çığ gelir, zirveye tırmanırsın.
3. **Terk Edilmiş Şehir:** yakıt biter, gece yağmur altında zehirli sisten kaçıp otopark çatısına çıkarsın.

Bölümü bitirince silahların, mermin, güçlendirmelerin ve yedek canların (bir fazlasıyla) seninle gelir. Açılan bölüm menüden doğrudan da seçilir: dağa rastgele 2 silah ve 3 güçlendirme, şehre 3 silah ve 4 güçlendirme seçimiyle başlarsın.
Her koşuda silahların yeri ve sunulan güçlendirmeler değişir. Bir koşu yaklaşık 2-4 dakika sürer.

## Açma
1. Godot'yu aç, **İçe Aktar (Import)** butonuna bas ve bu klasördeki `project.godot` dosyasını seç.
2. **F5** ile oyna. (İlk açılışta haritanın oluşması birkaç saniye sürer.)

## Nasıl oynanır
- **Fırtına** yola çıkınca peşine düşer. Durursan yetişir ve içinde can yakar.
- **Mermi sınırlı.** Yalnızca Şok tabancası sınırsızdır. Yaratıklar ölünce mermi (mavi) ve can (yeşil) düşürebilir.
- **Kontrol noktalarında** üç güçlendirmeden birini seçersin (1-2-3 tuşları ya da fare). Seçim koşu boyunca geçerlidir.
- **Yedek can** sınırlıdır: Kolay 4, Normal 2, Zor 1. Bitince koşu sona erer.
- **Yaratıklar yolun üstünde, önünde çıkar.** Sayıları geçen süreye değil gittiğin yola bağlıdır, yer yer sürü halinde yolu keserler. Dibine girerlerse yavaşlarsın, yani koşup geçmek çare değildir.
- **Final:** pistte 60 saniye dayan. Kaya Kral'ı yenersen helikopter hemen iner. Uzaktan kaya fırlatır (kızıl halkadan kaç), canı yarıya inince çıldırır. Helikopter inince yanına gidip **E** ile bin, fırtına artık pistte de durmaz.

## Silahlar
Oyuna Şok tabancasıyla başlarsın. Diğerleri yol boyunca mavi ışıklı kaidelerde durur ve her koşuda karışır.
İlk kaidede Pompalı ya da Otomatik tüfek, sağdaki tepe yolunda Plazma topu ya da Roketatar bulunur.

| Tuş | Silah | Alınca gelen mermi | Özellik |
|---|---|---|---|
| 1 | Şok tabancası | Sınırsız | Seri ateş |
| 2 | Pompalı | 18 | Yakında çok güçlü, 8 saçma |
| 3 | Otomatik tüfek | 100 | Çok hızlı seri ateş |
| 4 | Bomba atar | 8 | Kavisli atış, alan hasarı |
| 5 | Plazma topu | 8 | Güçlü, alan hasarı |
| 6 | Roketatar | 5 | En güçlü, geniş alan hasarı |

## Harita

Kamp → Orman → Çatal yol (sol kısa / sağ tepe yolu) → Nehir ve köprü (**kontrol noktası**) → Basamak taşlı dere → Kanyon (**kontrol noktası**) → Karakol (**kontrol noktası**) → Kütük köprülü yarık → Tahliye pisti

Yolu kesen devrilmiş ağaçların üstünden zıpla. Yarığa düşersen bir yedek can kaybedersin.

- Yedek canın varsa son kontrol noktasından devam edersin.
- Her kontrol noktasındaki yeşil **ikmal sandığına** dokununca canın ve merminin bir kısmı yenilenir.
- 4 saniye hasar almazsan canın kendiliğinden dolmaya başlar.

### Karlı Dağ
Düşen helikopter → Karlı orman → Donmuş göl → Yokuş (**kontrol noktası**) → Kütük köprülü yarık → Buz mağarası (**kontrol noktası**) → İglo kampı (**kontrol noktası**) → Zirve pisti

- **Göl kaygandır:** geç hızlanır, geç durursun. Atılma (Q) buzda yön değiştirmenin en kolay yolu.
- Zirvenin kenarından düşersen bir yedek can kaybedersin.
- Yaratıklar ilk bölümdekinden daha dayanıklı ve sert vurur. Finalde **Yeti** kar topu fırlatır.

### Terk Edilmiş Şehir
Meydan → Cadde → Viyadük (**kontrol noktası**) → Yıkıntı → Çökük yol → Metro tüneli (**kontrol noktası**) → Barikat (**kontrol noktası**) → Otopark rampası → Çatıdaki pist

- **Elektrikli sular:** önce kıvılcımlanır, sonra yaklaşık bir saniye çarpar. Bekle, üstünden zıpla ya da yanından geç. Yaratıkları da çarpar, onları suya çek.
- **Bombacı** yanına gelince bipler ve patlar. Uzaktan vurursan yanındaki yaratıkları yakar, sana zarar vermez.
- Çatının kenarından düşersen bir yedek can kaybedersin. Finalde **Demir Dev** araba fırlatır.

## Kontroller
| Tuş | İş |
|---|---|
| WASD | Yürü |
| Shift | Koş (dayanıklılık harcar) |
| Q / sağ tık | Atıl: kısa, hızlı kaçış. O anda hasar almazsın, dayanıklılık harcar |
| F | Buz Patlaması: 8 yaratıkta dolar, çevrendekileri 2,5 saniye dondurur (Kalkanlı donmaz). Donan yaratık %50 fazla hasar alır |
| G | Öfke: 25 yaratıkta dolar, çevreni patlatarak açılır. 5 saniye yaratıklar hasar veremez, mermi bitmez, iki kat hasar verirsin ve vuruşların patlar. Öldürdükçe uzar, en fazla 8 saniye sürer |
| Boşluk | Zıpla |
| Fare | Etrafa bak |
| Sol tık (basılı tut) | Ateş et |
| 1–6 / tekerlek | Silah seç |
| E | Helikoptere bin |
| R | Baştan başla |
| Esc | Duraklatma menüsü |

## Menü ve ayarlar
Oyun ana menüyle açılır. Oyun içinde **Esc** duraklatma menüsünü açar, pencereden çıkınca oyun kendiliğinden durur.

- **Oyun:** zorluk (yaratık canı ve hasarı), fare hassasiyeti, dikey bakışı ters çevirme, görüş alanı
- **Ses:** genel, efekt ve müzik düzeyi
- **Görüntü:** grafik kalitesi, tam ekran, VSync, FPS göstergesi

Ayarlar ve rekorlar kaydedilir. Dizüstü pildeyken ekran kartı yavaşlar; takılırsa grafik kalitesini **Düşük** yap.

## Yaratıklar
| Yaratık | Can | Saldırı |
|---|---|---|
| Vızvız (eşek arısı) | 25 | Havadan dalış |
| Tıkırtı (örümcek) | 30 | Hızlı atılır |
| Doktur Böceği | 35 | "Lüülüülüülü, doktur yok mu doktur?!" diye bağırarak koşar. Ölünce hep can bırakır |
| Zıpzıp | 40 | Üstüne atılır, ölünce ikiye bölünür |
| Kıvılcım | 45 | Çok hızlı atılır |
| Çatırtı (robot) | 80 | Uzaktan lazer atar |
| Kayakafa | 150 | Yere vurup şok dalgası yapar, patlamalarla savrulmaz |
| Penguen (dağ) | 40 | Uzaktan göbeğinin üstünde kayarak çarpar |
| Kartopu (dağ) | 65 | Hızla yuvarlanır ama geç döner, yana kaç. Ölünce ikiye bölünür |
| Buzcu (dağ) | 60 | Uzaktan buz atar, vurursa 1,6 saniye yavaşlarsın |
| Drone (şehir) | 30 | Havadan lazer atar |
| Bombacı (şehir) | 40 | Koşup yanında patlar |
| Robot Köpek (şehir) | 45 | Çok hızlı koşar, üstüne atılır |

**Seçkin yaratıklar** daha iri ve parlaktır, her sürünün bir seçkini olur. Ölünce mermi ve daha çok yetenek şarjı bırakırlar.
- **Kalkanlı (altın):** önce kalkanını kırmalısın. Kalkan durdukça donmaz ve savrulmaz.
- **Çoban (yeşil):** uzak durur ve 2,5 saniyede bir çevresindeki yaralıları iyileştirir. Önce onu vur.

Tahliyeye yaklaştıkça yaratıklar %30'a kadar daha dayanıklı olur.

## Dosyalar
- `scripts/map.gd`: arazi, nehir, köprü, orman, kanyon, karakol, yarık, tahliye pisti, silah yerleri
- `scripts/city.gd`, `scripts/shocks.gd`: şehir bölümü ve elektrikli sular
- `scripts/main.gd`: hedef, kontrol noktaları, rastgele spawn, mermiler, patlamalar, efektler
- `scripts/creature.gd`: yaratık modelleri, yapay zekâsı, saldırıları (`DATA` tablosunda can, hız ve hasar)
- `scripts/player.gd`: oyuncu ve silahlar (`WEAPONS` tablosunda hasar ve atış hızı)
- `scripts/hud.gd`, `scripts/vx.gd`: arayüz, modeller ve malzemeler
- `scripts/storm.gd`, `scripts/finale.gd`, `scripts/drops.gd`: fırtına, final ve düşen eşyalar
- `scripts/upgrade_ui.gd`, `scripts/end_ui.gd`: güçlendirme seçimi ve bitiş ekranı (`UPGRADES` listesi `main.gd` içinde)
- `scripts/sfx.gd`: ses ve müzik. Sesler `python tools/ses_uret.py` ile üretilir. Yalnızca Doktur Böceği'nin repliği Windows'un Türkçe sesinden (Tolga) gelir: `tools/doktur_ham.ps1`
- `scripts/menu.gd`, `scripts/menu_ui.gd`: ana menü sahnesi, ortak menü arayüzü
- `scripts/game.gd`: ayarlar, rekorlar, kalite seviyeleri, yükleme ekranı (otomatik yüklenir)
- `scripts/fx.gd`: tekrar kullanılan efekt havuzu
- `shaders/`: arazi, çimen ve su shader'ları
