import SwiftUI
import UIKit

struct TendiesPreviewSheet: View {
    let item: TendiesWallpaper
    @ObservedObject var viewModel: PocketCatalogViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var frameIndex: Int = 0

    private let timer = Timer.publish(every: 0.14, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if !item.frameDatas.isEmpty,
                   let data = item.frameDatas[safe: frameIndex] ?? item.frameDatas.first,
                   let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .padding()
                }
            }
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .onReceive(timer) { _ in
                guard item.isAnimated && item.frameDatas.count > 1 else { return }
                frameIndex = (frameIndex + 1) % item.frameDatas.count
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Закрыть") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Применить") {
                        viewModel.saveFrameToPhotos(item)
                        if let url = URL(string: "App-Prefs:Wallpaper"), UIApplication.shared.canOpenURL(url) {
                            UIApplication.shared.open(url)
                        } else if let fallback = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(fallback)
                        }
                        dismiss()
                    }
                }
                ToolbarItem(placement: .bottomBar) {
                    Button(role: .destructive) {
                        Task {
                            await viewModel.deleteWallpaper(item)
                            dismiss()
                        }
                    } label: {
                        Label("Удалить", systemImage: "trash")
                    }
                }
            }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
