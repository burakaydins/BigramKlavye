# Türkçe Bigram Dil Modeli ile Sonraki Kelime Tahmini

Türkçe haber derlemiyle eğitilen bigram modeli ve sonraki kelimeyi öneren SwiftUI uygulaması. Ayrıntılar: [proje raporu](rapor/rapor.pdf).

## Ekran görüntüleri

| Yaz | Keşfet | Değerlendir |
| --- | --- | --- |
| <img src="screenshots/yaz.png" width="250" alt="Yaz ekranı: yazılan son kelimeye göre üç öneri"> | <img src="screenshots/kesfet.png" width="250" alt="Keşfet ekranı: bir kelimeden sonra gelen olasılıklar"> | <img src="screenshots/degerlendir.png" width="250" alt="Değerlendir ekranı: eğitim verisine göre doğruluk grafiği"> |

## Klasörler

| Klasör | İçerik |
| --- | --- |
| `python/bigram.py` | Türkçe küçük harf dönüşümü, tokenizasyon, bigram sayımı, MLE ve Laplace olasılıkları, ilk-3 tahmin, dışa aktarım |
| `python/experiments.py` | 6 farklı eğitim boyutunda deney (S1 ve S2) |
| `results/` | `results.json` ve her boyut için uygulamaya gömülebilir `bigram_top3_<N>.tsv` |
| `ios/BigramKlavye/` | SwiftUI uygulaması (Xcode 26, iOS 17+) |
| `swift-bench/` | Uygulamadaki `BigramModel.swift` ile yükleme ve öneri süresi ölçümü |
| `swift-test/` | Metin ayrıştırma ve model yükleme kontrolleri |
| `rapor/` | Proje raporu |
| `screenshots/` | Uygulamanın simülatör ekran görüntüleri |

## Çalıştırma

```bash
# 1) Derlem (Leipzig Corpora Collection, CC BY)
mkdir -p corpus_raw && cd corpus_raw
curl -LO https://downloads.wortschatz-leipzig.de/corpora/tur_news_2020_300K.tar.gz
tar xzf tur_news_2020_300K.tar.gz && cd ..

# 2) Deneyler (~6 dk, yalnız standart kütüphane)
cd python && python3 experiments.py ../corpus_raw/tur_news_2020_300K/tur_news_2020_300K-sentences.txt ../results && cd ..

# 3) Modeli uygulamaya kopyala ve aç
cp results/bigram_top3_269954.tsv ios/BigramKlavye/BigramKlavye/Kaynaklar/bigram_top3.tsv
open ios/BigramKlavye/BigramKlavye.xcodeproj

# 4) Swift hız ölçümü
swiftc -O -enable-bare-slash-regex -o swift-bench/bench ios/BigramKlavye/BigramKlavye/Model/BigramModel.swift swift-bench/main.swift
./swift-bench/bench results
```

Rastgele tohum 42 olduğundan sonuçlar aynı derlemle birebir tekrarlanır.
