# Vadi Geçidi (Godot 4.7)

Fırtına arkanda, helikopter önünde. 450 metrelik vadiyi geç, pisti 60 saniye savun ve kaç.
Her koşuda silahların yeri ve sunulan güçlendirmeler değişir. Bir koşu yaklaşık 2-4 dakika sürer.

## Açma
1. Godot'yu aç, **İçe Aktar (Import)** butonuna bas ve bu klasördeki `project.godot` dosyasını seç.
2. **F5** ile oyna. (İlk açılışta haritanın oluşması birkaç saniye sürer.)

## Nasıl oynanır
- **Fırtına** yola çıkınca peşine düşer. Durursan yetişir ve içinde can yakar.
- **Mermi sınırlı.** Yalnızca Şok tabancası sınırsızdır. Yaratıklar ölünce mermi (mavi) ve can (yeşil) düşürebilir.
- **Kontrol noktalarında** üç güçlendirmeden birini seçersin (1-2-3 tuşları ya da fare). Seçim koşu boyunca geçerlidir.
- **Yedek can** sınırlıdır: Kolay 4, Normal 2, Zor 1. Bitince koşu sona erer.
- **Final:** pistte 60 saniye dayan. Kaya Kral'ı yenersen helikopter hemen iner.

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

## Kontroller
| Tuş | İş |
|---|---|
| WASD | Yürü |
| Shift | Koş (dayanıklılık harcar) |
| Boşluk | Zıpla |
| Fare | Etrafa bak |
| Sol tık (basılı tut) | Ateş et |
| 1–6 / tekerlek | Silah seç |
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
| Zıpzıp | 40 | Üstüne atılır, ölünce ikiye bölünür |
| Kıvılcım | 45 | Çok hızlı atılır |
| Çatırtı (robot) | 80 | Uzaktan lazer atar |
| Kayakafa | 150 | Yere vurup şok dalgası yapar, patlamalarla savrulmaz |

Tahliyeye yaklaştıkça yaratıklar %30'a kadar daha dayanıklı olur.

## Dosyalar
- `scripts/map.gd`: arazi, nehir, köprü, orman, kanyon, karakol, yarık, tahliye pisti, silah yerleri
- `scripts/main.gd`: hedef, kontrol noktaları, rastgele spawn, mermiler, patlamalar, efektler
- `scripts/creature.gd`: yaratık modelleri, yapay zekâsı, saldırıları (`DATA` tablosunda can, hız ve hasar)
- `scripts/player.gd`: oyuncu ve silahlar (`WEAPONS` tablosunda hasar ve atış hızı)
- `scripts/hud.gd`, `scripts/vx.gd`: arayüz, modeller ve malzemeler
- `scripts/storm.gd`, `scripts/finale.gd`, `scripts/drops.gd`: fırtına, final ve düşen eşyalar
- `scripts/upgrade_ui.gd`, `scripts/end_ui.gd`: güçlendirme seçimi ve bitiş ekranı (`UPGRADES` listesi `main.gd` içinde)
- `scripts/sfx.gd`: ses ve müzik. Sesler `python tools/ses_uret.py` ile üretilir, dış kaynak yoktur
- `scripts/menu.gd`, `scripts/menu_ui.gd`: ana menü sahnesi, ortak menü arayüzü
- `scripts/game.gd`: ayarlar, rekorlar, kalite seviyeleri, yükleme ekranı (otomatik yüklenir)
- `scripts/fx.gd`: tekrar kullanılan efekt havuzu
- `shaders/`: arazi, çimen ve su shader'ları
