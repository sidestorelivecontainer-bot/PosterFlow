import SwiftUI

struct SettingsModalView: View {
    @ObservedObject var viewModel: PocketCatalogViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("О приложении") {
                    LabeledContent("Приложение", value: "Pocket Poster / PosterFlow")
                    LabeledContent("Версия", value: "3.2.2 (BETA 3)")
                    LabeledContent("Формат", value: ".tendies")
                }

                Section("Управление") {
                    Button {
                        Task { await viewModel.resetCollections() }
                    } label: {
                        Label("Сбросить коллекции", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}
