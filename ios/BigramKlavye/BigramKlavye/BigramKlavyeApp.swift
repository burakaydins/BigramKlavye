import SwiftUI

@main
struct BigramKlavyeApp: App {
    @State private var predictor = Predictor()

    var body: some Scene {
        WindowGroup {
            Group {
                if let error = predictor.error {
                    ContentUnavailableView("Model yüklenemedi", systemImage: "exclamationmark.triangle", description: Text(error))
                } else if let model = predictor.model {
                    AnaSekmeler(model: model)
                } else {
                    ProgressView("Leipzig modeli yükleniyor…")
                }
            }
            .task { await predictor.load() }
        }
    }
}
