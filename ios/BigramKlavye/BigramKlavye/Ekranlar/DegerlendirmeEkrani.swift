import Charts
import SwiftUI

// MARK: - Değerlendir

private struct EgriNoktasi: Identifiable {
    let sentenceCount: Int
    let tokenCount: Int
    let top3: Double
    let modelMB: Double // Ondalık MB (bayt / 1.000.000)
    var id: Int { sentenceCount }

    static let all: [EgriNoktasi] = [
        .init(sentenceCount: 10_000, tokenCount: 138_937, top3: 0.1346, modelMB: 0.674),
        .init(sentenceCount: 25_000, tokenCount: 348_706, top3: 0.1531, modelMB: 1.334),
        .init(sentenceCount: 50_000, tokenCount: 695_537, top3: 0.1664, modelMB: 2.131),
        .init(sentenceCount: 100_000, tokenCount: 1_391_931, top3: 0.1785, modelMB: 3.318),
        .init(sentenceCount: 200_000, tokenCount: 2_778_155, top3: 0.1887, modelMB: 4.988),
        .init(sentenceCount: 269_954, tokenCount: 3_745_208, top3: 0.1923, modelMB: 5.918)
    ]
}

struct DegerlendirmeEkrani: View {
    let model: BigramModel
    @State private var grafik: Grafik = .dogruluk

    enum Grafik: String, CaseIterable { case dogruluk = "Doğruluk", boyut = "Model boyutu" }
    private let locale = Locale(identifier: "tr_TR")

    var body: some View {
        NavigationStack {
            List {
                Section("Leipzig modeli") {
                    Satir("Derlem", "tur_news_2020_300K")
                    Satir("Eğitim cümlesi", "269.954")
                    Satir("Eğitim kelimesi", "3.745.208")
                    Satir("Test cümlesi", "29.994")
                    Satir("Test konumu", "405.296")
                    Satir("Uygulamaya gömülü bağlam", model.contextCount.formatted(.number.locale(locale)))
                    Satir("Yöntem", "Bigram, MLE")
                }

                Section {
                    Satir("İlk 3 öneride doğru", yuzde(0.1923), vurgu: true)
                    Satir("İlk öneri doğru", yuzde(0.1143))
                    Satir("Python model boyutu", "5,9 MB")
                    Satir("Swift öneri süresi (rapor)", "yaklaşık 10 µs")
                } header: {
                    Text("Test sonuçları")
                } footer: {
                    Text("Başarı oranları, rapordaki sabit Leipzig test kümesinde Python ile ölçülmüştür.")
                }

                Section {
                    Picker("Grafik", selection: $grafik) {
                        ForEach(Grafik.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)

                    Chart(EgriNoktasi.all) { nokta in
                        let x = Double(nokta.tokenCount) / 1000
                        let y = grafik == .dogruluk ? nokta.top3 * 100 : nokta.modelMB
                        LineMark(x: .value("Eğitim (bin kelime)", x), y: .value(grafik.rawValue, y))
                            .interpolationMethod(.monotone)
                            .lineStyle(StrokeStyle(lineWidth: 2))
                        PointMark(x: .value("Eğitim (bin kelime)", x), y: .value(grafik.rawValue, y))
                            .symbolSize(40)
                    }
                    .chartXAxisLabel("Eğitim verisi (bin kelime)")
                    .chartYAxisLabel(grafik == .dogruluk ? "İlk 3'te doğru (%)" : "Model boyutu (MB)")
                    .chartYScale(domain: grafik == .dogruluk ? 0...22 : 0...6)
                    .frame(height: 230)
                    .padding(.vertical, 6)
                } header: {
                    Text("Eğitim verisi büyüdükçe")
                } footer: {
                    Text("Aynı Leipzig test kümesi, eğitim verisinin 10 bin ile 269.954 cümle arasındaki alt kümeleriyle değerlendirildi.")
                }

                Section("Uygulama bilgisi") {
                    Satir("Model dosyası", "bigram_top3.tsv")
                    Satir("Dil ve arayüz", "SwiftUI")
                    Satir("İnternet bağlantısı", "Gerekmez")
                }
            }
            .navigationTitle("Değerlendirme")
        }
    }

    private func yuzde(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(1)).locale(locale))
    }
}

private struct Satir: View {
    let baslik: String
    let deger: String
    var vurgu = false

    init(_ baslik: String, _ deger: String, vurgu: Bool = false) {
        self.baslik = baslik
        self.deger = deger
        self.vurgu = vurgu
    }

    var body: some View {
        LabeledContent(baslik) {
            Text(deger)
                .monospacedDigit()
                .fontWeight(vurgu ? .bold : .regular)
                .foregroundStyle(vurgu ? Color.accentColor : .secondary)
        }
    }
}
