import Foundation
let m = try! BigramModel(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let cases = ["", "Milli ", "milli eği", "Türkiye'nin ", "Türkiye’nin ", "IŞIK ", "İstanbul ", "Bitti. ", "Bitti.", "2020 yılında ", "Saat 15 ", "ve, ", "\"Sağlık ", "Sağlık\n", "  "]
for c in cases {
    let r = m.suggestions(for: c)
    print("\(c.debugDescription.padding(toLength: 18, withPad: " ", startingAt: 0)) ctx=\(r.context.padding(toLength: 14, withPad: " ", startingAt: 0)) known=\(r.known) -> \(r.items.map(\.word))")
}
