import Foundation

/// Python tarafında hesaplanan bigram tablosunu yükler: her önceki kelime için
/// en olası 3 sonraki kelime ve P(w_n | w_{n-1}) değerleri.
struct Suggestion: Hashable {
    let word: String
    let probability: Double
}

final class BigramModel {
    static let sentenceStart = "<s>"

    private(set) var table: [String: [Suggestion]] = [:]
    private(set) var fallback: [Suggestion] = []
    private(set) var loadSeconds: Double = 0

    init(contentsOf url: URL) throws {
        let start = Date()
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        table.reserveCapacity(120_000)
        // Dosya bayt bayt taranır: String.split ile satır satır ayırmaktan ~4 kat hızlı.
        // Satır biçimi: önceki<TAB>kelime:olasılık<TAB>kelime:olasılık<TAB>kelime:olasılık
        data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            let bytes = raw.bindMemory(to: UInt8.self)
            let tab: UInt8 = 9, newline: UInt8 = 10, colon: UInt8 = 58
            var i = 0
            let n = bytes.count
            func string(_ from: Int, _ to: Int) -> String {
                String(decoding: UnsafeBufferPointer(rebasing: bytes[from..<to]), as: UTF8.self)
            }
            while i < n {
                var lineEnd = i
                while lineEnd < n && bytes[lineEnd] != newline { lineEnd += 1 }
                var fieldStart = i
                var key: String?
                var preds: [Suggestion] = []
                preds.reserveCapacity(3)
                var j = i
                while j <= lineEnd {
                    if j == lineEnd || bytes[j] == tab {
                        if key == nil {
                            key = string(fieldStart, j)
                        } else {
                            // Kelimenin içinde ':' olmaz; son ':' olasılığı ayırır.
                            var c = j - 1
                            while c > fieldStart && bytes[c] != colon { c -= 1 }
                            if c > fieldStart {
                                var p = 0.0, scale = 0.0
                                for k in (c + 1)..<j {
                                    let b = bytes[k]
                                    if b == 46 { scale = 1 } else if b >= 48 && b <= 57 {
                                        p = p * 10 + Double(b - 48)
                                        if scale > 0 { scale *= 10 }
                                    }
                                }
                                preds.append(Suggestion(word: string(fieldStart, c), probability: scale > 0 ? p / scale : p))
                            }
                        }
                        fieldStart = j + 1
                    }
                    j += 1
                }
                if let key, !preds.isEmpty {
                    if key == "#fallback" { fallback = preds } else { table[key] = preds }
                }
                i = lineEnd + 1
            }
        }
        loadSeconds = Date().timeIntervalSince(start)
    }

    var contextCount: Int { table.count }

    /// Önceki kelimeye göre en olası 3 kelime. Bilinmeyen bağlamda en sık kelimelere geri çekilir.
    func predict(after previous: String) -> (suggestions: [Suggestion], known: Bool) {
        if let s = table[previous] { return (s, true) }
        return (fallback, false)
    }

    /// Yazılan metni (bağlam kelimesi, yarım kelime) olarak ayırır.
    /// Python'daki turkish_lower + tokenize ile aynı kurallar kullanılır.
    /// "milli eği" -> ("milli", "eği"); "milli " -> ("milli", ""); "Bitti. " -> ("<s>", "")
    static func split(_ text: String) -> (context: String, prefix: String) {
        // iPhone klavyesi kesme işaretini ’ olarak yazar; modelde ' kullanıldı.
        let lowered = text.lowercased(with: Locale(identifier: "tr_TR")).replacingOccurrences(of: "’", with: "'")
        var prefix = ""
        var head = Substring(lowered)
        if let last = lowered.last, !last.isWhitespace, !".,!?;:".contains(last) {
            let start = lowered.lastIndex(where: { $0.isWhitespace }).map(lowered.index(after:)) ?? lowered.startIndex
            // Kelimenin önündeki tırnak, parantez gibi işaretler ön eke dahil edilmez.
            prefix = String(lowered[start...].drop(while: { !$0.isLetter && !$0.isNumber }))
            head = lowered[..<start]
        }
        if let last = head.last(where: { !$0.isWhitespace }), ".!?".contains(last) {
            return (sentenceStart, prefix)
        }
        guard let token = head.matches(of: tokenPattern).last.map({ String($0.output) }) else {
            return (sentenceStart, prefix)
        }
        return (token.first!.isNumber ? "<sayı>" : token, prefix)
    }

    /// Bağlama göre öneriler; yarım kelime varsa ona uyanlar süzülür.
    func suggestions(for text: String) -> (context: String, items: [Suggestion], known: Bool) {
        let (ctx, prefix) = Self.split(text)
        let (items, known) = predict(after: ctx)
        return (ctx, prefix.isEmpty ? items : items.filter { $0.word.hasPrefix(prefix) }, known)
    }

    /// Ekranda gösterilecek bağlam adı.
    static func displayName(of context: String) -> String {
        switch context {
        case sentenceStart: "cümle başı"
        case "<sayı>": "sayı"
        default: context
        }
    }

    static let tokenPattern = /[a-zçğıöşüâîû0-9]+(?:['’\-][a-zçğıöşüâîû0-9]+)*/
}
