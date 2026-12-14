import SwiftUI

// MARK: - Yaz

struct YazmaEkrani: View {
    let model: BigramModel

    @State private var metin = ""
    @State private var aciklamaAcik = true
    @FocusState private var odak: Bool

    private var sonuc: (context: String, items: [Suggestion], known: Bool) {
        model.suggestions(for: metin)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    TextEditor(text: $metin)
                        .focused($odak)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.sentences)
                        .font(.title3)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 12)
                        .padding(.top, 8)

                    if metin.isEmpty {
                        Text("Bir cümle yazın. Model, son kelimeye göre öneriler sunar…")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 17)
                            .padding(.top, 16)
                            .allowsHitTesting(false)
                    }
                }

                if aciklamaAcik {
                    AciklamaPaneli(context: sonuc.context, items: sonuc.items, known: sonuc.known)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer(minLength: 0)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                OneriCubugu(oneriler: sonuc.items, sec: sec)
            }
            .navigationTitle("Sonraki Kelime")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        withAnimation(.snappy) { aciklamaAcik.toggle() }
                    } label: {
                        Label("Açıklama", systemImage: aciklamaAcik ? "function" : "info.circle")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if odak {
                        Button("Klavyeyi kapat", systemImage: "keyboard.chevron.compact.down") {
                            odak = false
                        }
                    }
                    Button("Temizle", systemImage: "trash") { metin = "" }
                        .disabled(metin.isEmpty)
                }
            }
        }
    }

    private func sec(_ oneri: Suggestion) {
        var yeni = metin
        let (_, onEk) = BigramModel.split(metin)
        if !onEk.isEmpty {
            while let c = yeni.last, c.isLetter || c.isNumber || c == "'" || c == "’" || c == "-" {
                yeni.removeLast()
            }
        } else if let son = yeni.last, !son.isWhitespace {
            yeni += " "
        }
        let kelime = sonuc.context == BigramModel.sentenceStart
            ? turkceIlkHarfiBuyut(oneri.word) : oneri.word
        metin = yeni + kelime + " "
    }
}

private struct OneriCubugu: View {
    let oneriler: [Suggestion]
    let sec: (Suggestion) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(oneriler.enumerated()), id: \.element.word) { index, oneri in
                if index > 0 { Divider().frame(height: 34) }
                Button { sec(oneri) } label: {
                    VStack(spacing: 3) {
                        Text(oneri.word)
                            .font(.headline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(oneri.probability > 0
                             ? oneri.probability.formatted(.percent.precision(.fractionLength(1)).locale(Locale(identifier: "tr_TR")))
                             : "sık kelime")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Öneri: \(oneri.word)")
            }
            if oneriler.isEmpty {
                Text("Bu ön eke uyan öneri yok")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 54)
            }
        }
        .padding(.horizontal, 4)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

private struct AciklamaPaneli: View {
    let context: String
    let items: [Suggestion]
    let known: Bool

    private let locale = Locale(identifier: "tr_TR")

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Bağlam").font(.caption).foregroundStyle(.secondary)
                Text(BigramModel.displayName(of: context)).font(.subheadline.weight(.semibold))
                Spacer()
                Text("Leipzig bigram modeli")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !known {
                Label("Bağlam modelde yok; en sık kelimeler gösteriliyor.", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            ForEach(items, id: \.word) { item in
                if item.probability > 0 {
                    Text("P(\(item.word) | \(BigramModel.displayName(of: context))) = "
                         + item.probability.formatted(.number.precision(.fractionLength(4)).locale(locale)))
                        .font(.caption.monospaced())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
    }
}
