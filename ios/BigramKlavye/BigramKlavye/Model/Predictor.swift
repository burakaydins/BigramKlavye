import Observation
import Foundation

@Observable
final class Predictor {
    var model: BigramModel?
    var error: String?

    func load() async {
        guard model == nil,
              let url = Bundle.main.url(forResource: "bigram_top3", withExtension: "tsv", subdirectory: "Kaynaklar")
                ?? Bundle.main.url(forResource: "bigram_top3", withExtension: "tsv") else {
            if model == nil { error = "bigram_top3.tsv uygulama paketinde bulunamadı." }
            return
        }
        do {
            let loaded = try await Task.detached(priority: .userInitiated) {
                try BigramModel(contentsOf: url)
            }.value
            model = loaded
        } catch {
            self.error = error.localizedDescription
        }
    }
}
