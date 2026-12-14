import Foundation

func turkceIlkHarfiBuyut(_ text: String) -> String {
    guard let first = text.first else { return text }
    return String(first).uppercased(with: Locale(identifier: "tr_TR")) + text.dropFirst()
}
