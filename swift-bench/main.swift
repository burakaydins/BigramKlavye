import Foundation
// Uygulamadaki BigramModel.swift ile aynı kod; yükleme ve tahmin süresini ölçer.
let dir = CommandLine.arguments[1]
for size in [10000, 25000, 50000, 100000, 200000, 269954] {
    let url = URL(fileURLWithPath: "\(dir)/bigram_top3_\(size).tsv")
    var loads: [Double] = []
    var m: BigramModel!
    for _ in 0..<3 { m = try! BigramModel(contentsOf: url); loads.append(m.loadSeconds) }
    let keys = Array(m.table.keys)
    let n = 200_000
    let t = Date()
    var hits = 0
    for i in 0..<n { hits += m.suggestions(for: keys[i % keys.count] + " ").items.count }
    let us = Date().timeIntervalSince(t) / Double(n) * 1e6
    print("\(size)\tbaglam=\(m.contextCount)\tyukleme_ms=\(Int(loads.min()! * 1000))\toneri_us=\(String(format: "%.2f", us))\t\(hits > 0)")
}
