import SwiftUI

// MARK: - Keşfet

struct KesifEkrani: View {
    let model: BigramModel

    @State private var aranan = "çok"
    @State private var uretilen: [String] = []

    private let hizliSecimler = ["<s>", "bir", "çok", "her", "ne", "daha", "güzel", "türkiye"]
    private let locale = Locale(identifier: "tr_TR")

    private var anahtar: String {
        let metin = aranan.trimmingCharacters(in: .whitespacesAndNewlines)
        if metin == BigramModel.sentenceStart { return metin }
        let lowered = metin.lowercased(with: locale)
        return lowered.matches(of: BigramModel.tokenPattern).last.map { String($0.output) } ?? ""
    }

    private var sonuc: (suggestions: [Suggestion], known: Bool) {
        model.predict(after: anahtar)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Bir kelime yazın", text: $aranan)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.title3)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(hizliSecimler, id: \.self) { kelime in
                                Button(kelime) { aranan = kelime }
                                    .buttonStyle(.bordered)
                                    .tint(anahtar == kelime ? Color.accentColor : Color.secondary)
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                } header: {
                    Text("Önceki kelime")
                }

                Section {
                    if sonuc.known {
                        ForEach(Array(sonuc.suggestions.enumerated()), id: \.element.word) { index, item in
                            OlasilikSatiri(sira: index + 1, item: item,
                                           oran: enYuksekOlasilik > 0 ? item.probability / enYuksekOlasilik : 0)
                        }
                    } else {
                        Text("Bu bağlam Leipzig modelinde yok. Model en sık kelimelerle yedek öneri veriyor.")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                        ForEach(Array(sonuc.suggestions.enumerated()), id: \.element.word) { index, item in
                            OlasilikSatiri(sira: index + 1, item: item, oran: 0)
                        }
                    }
                } header: {
                    Text("«\(BigramModel.displayName(of: anahtar))» sonrasında")
                } footer: {
                    Text("Gösterilen olasılıklar Python’da eğitilen Leipzig bigram modelinden gelir. Uygulama dosyasında her bağlam için en olası üç devam tutulur.")
                }

                Section {
                    Button("Cümle üret", systemImage: "text.append") { cumleUret() }
                    ForEach(Array(uretilen.enumerated()), id: \.offset) { _, cumle in
                        Text(cumle).font(.body.italic())
                    }
                } header: {
                    Text("Modelden cümle üret")
                } footer: {
                    Text("Her adımda saklanan üç devamdan, modeldeki olasılıklarıyla orantılı olarak seçim yapılır.")
                }
            }
            .navigationTitle("Keşfet")
        }
    }

    private var enYuksekOlasilik: Double {
        sonuc.suggestions.map(\.probability).max() ?? 0
    }

    private func cumleUret() {
        var current = sonuc.known ? anahtar : BigramModel.sentenceStart
        var words: [String] = current == BigramModel.sentenceStart ? [] : [current]

        for _ in 0..<12 {
            let next = model.predict(after: current).suggestions
            guard let selected = agirlikliSec(next) else { break }
            words.append(selected.word)
            current = selected.word
        }
        guard !words.isEmpty else { return }
        uretilen.insert(turkceIlkHarfiBuyut(words.joined(separator: " ")) + "…", at: 0)
        if uretilen.count > 5 { uretilen.removeLast() }
    }

    private func agirlikliSec(_ items: [Suggestion]) -> Suggestion? {
        guard !items.isEmpty else { return nil }
        let toplam = items.reduce(0.0) { $0 + max(0, $1.probability) }
        guard toplam > 0 else { return items.randomElement() }
        var secim = Double.random(in: 0..<toplam)
        for item in items {
            secim -= max(0, item.probability)
            if secim < 0 { return item }
        }
        return items.last
    }
}

private struct OlasilikSatiri: View {
    let sira: Int
    let item: Suggestion
    let oran: Double
    private let locale = Locale(identifier: "tr_TR")

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(sira).").foregroundStyle(.secondary).monospacedDigit()
                Text(item.word).font(.headline)
                Spacer()
                Text(item.probability > 0
                     ? item.probability.formatted(.percent.precision(.fractionLength(1)).locale(locale))
                     : "yedek")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: max(4, geo.size.width * oran), height: 6)
            }
            .frame(height: 6)
        }
        .padding(.vertical, 3)
    }
}
