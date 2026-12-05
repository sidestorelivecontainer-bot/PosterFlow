import Foundation
import SwiftUI
import UIKit

@MainActor
final class PosterCatalogViewModel: ObservableObject {
    @Published private(set) var posters: [PosterAsset] = []
    @Published var selectedCollection: String = "All"
    @Published var searchQuery: String = ""
    @Published var activePreview: PosterAsset?
    @Published var statusMessage: String?

    private let repository: PosterRepository

    init(repository: PosterRepository) {
        self.repository = repository
        Task { await reload() }
    }

    var collections: [String] {
        let names = Set(posters.map(\.collection))
        return ["All"] + names.sorted()
    }

    var filteredPosters: [PosterAsset] {
        posters.filter { item in
            let matchesCollection = selectedCollection == "All" || item.collection == selectedCollection
            let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = trimmed.isEmpty
                || item.title.lowercased().contains(trimmed)
                || item.tags.contains { $0.lowercased().contains(trimmed) }
            return matchesCollection && matchesQuery
        }
    }

    func reload() async {
        posters = await repository.allAssets()
    }

    func importImageData(_ data: Data, title: String, collection: String, tags: [String] = []) async {
        guard let uiImage = UIImage(data: data) else {
            statusMessage = PosterStorageError.invalidImageData.localizedDescription
            return
        }
        let ratio = uiImage.size.height > 0 ? uiImage.size.width / uiImage.size.height : 9.0 / 19.5
        let asset = PosterAsset(
            title: title,
            collection: collection,
            imageData: data,
            aspectRatio: ratio,
            tags: tags
        )
        do {
            try await repository.upsert(asset)
            await reload()
            statusMessage = "Imported \(title)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func deletePoster(_ asset: PosterAsset) async {
        do {
            try await repository.remove(id: asset.id)
            if activePreview?.id == asset.id {
                activePreview = nil
            }
            await reload()
            statusMessage = "Removed \(asset.title)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func saveToPhotoLibrary(_ asset: PosterAsset) {
        guard let image = UIImage(data: asset.imageData) else {
            statusMessage = PosterStorageError.invalidImageData.localizedDescription
            return
        }
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        statusMessage = "Saved \(asset.title) to Photos"
    }
}
