import Foundation
// Bayt ayrıştırıcının sonucu, basit String.split ayrıştırmasıyla birebir aynı mı?
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let m = try! BigramModel(contentsOf: url)
var ref: [String: [Suggestion]] = [:]
for line in try! String(contentsOf: url, encoding: .utf8).split(separator: "\n") {
    let cols = line.split(separator: "\t")
    ref[String(cols[0])] = cols.dropFirst().map { c in let i = c.lastIndex(of: ":")!; return Suggestion(word: String(c[..<i]), probability: Double(c[c.index(after: i)...])!) }
}
var bad = 0
for (k, v) in ref where k != "#fallback" {
    let got = m.table[k] ?? []
    if got.map(\.word) != v.map(\.word) || zip(got, v).contains(where: { abs($0.probability - $1.probability) > 1e-9 }) { bad += 1; if bad < 4 { print("FARK", k, got, v) } }
}
print("anahtar", ref.count - 1, "tablo", m.table.count, "fark", bad, "fallback", m.fallback.map(\.word), "yukleme_ms", Int(m.loadSeconds * 1000))
