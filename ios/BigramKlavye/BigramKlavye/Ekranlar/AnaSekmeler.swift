import SwiftUI

struct AnaSekmeler: View {
    let model: BigramModel

    var body: some View {
        TabView {
            YazmaEkrani(model: model)
                .tabItem { Label("Yaz", systemImage: "keyboard") }
            KesifEkrani(model: model)
                .tabItem { Label("Keşfet", systemImage: "magnifyingglass") }
            DegerlendirmeEkrani(model: model)
                .tabItem { Label("Değerlendir", systemImage: "chart.xyaxis.line") }
        }
        .tint(.accentColor)
    }
}
