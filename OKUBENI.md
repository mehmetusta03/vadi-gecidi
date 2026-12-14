# Vadi Geçidi (Godot 4.7)

Amaç: güneydeki kamptan kuzeydeki helikopter pistine (tahliye noktasına) ulaşmak. Yol yaklaşık 450 m.
Yaratıklar yol boyunca rastgele yerlerden çıkar. Hepsini öldürmen gerekmez; savaş ya da kaç.

## Açma
1. Godot'yu aç, **İçe Aktar (Import)** butonuna bas ve bu klasördeki `project.godot` dosyasını seç.
2. **F5** ile oyna. (İlk açılışta haritanın oluşması birkaç saniye sürer.)

## Silahlar
Oyuna sadece **Şok tabancası** ile başlarsın. Diğer silahlar yol boyunca mavi ışıklı kaidelerde durur, üstünden geçince alırsın. Her biri bir öncekinden güçlüdür.

| Tuş | Silah | Nerede | Özellik |
|---|---|---|---|
| 1 | Şok tabancası | Başlangıç | Seri ateş |
| 2 | Pompalı | Orman, yolun sağı | Yakında çok güçlü, 8 saçma |
| 3 | Otomatik tüfek | Köprüden sonra | Çok hızlı seri ateş |
| 4 | Bomba atar | Kanyon girişi | Kavisli atış, alan hasarı |
| 5 | Plazma topu | Sağdaki tepe yolu ya da kanyonun içi | Güçlü, alan hasarı |
| 6 | Roketatar | Karakol | En güçlü, geniş alan hasarı |

Sol tıkı basılı tutunca tüm silahlar sürekli ateş eder. Yaratıkların canı başlarının üstünde görünür.

## Harita

Kamp → Orman → Çatal yol (sol kısa / sağ tepe yolu) → Nehir ve köprü (**kontrol noktası**) → Basamak taşlı dere → Kanyon (**kontrol noktası**) → Karakol (**kontrol noktası**) → Kütük köprülü yarık → Tahliye pisti

Yolu kesen devrilmiş ağaçların üstünden zıpla. Yarığa düşersen ölürsün.

- Ölünce son kontrol noktasından devam edersin.
- Her kontrol noktasındaki yeşil **ikmal sandığına** dokununca canın yenilenir.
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
| Esc | Fareyi serbest bırak |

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
- `shaders/`: arazi, çimen ve su shader'ları
