import Foundation
import SwiftUI
import UIKit

@MainActor
final class PosterCatalogViewModel: ObservableObject {
    @Published private(set) var posters: [PosterAsset] = []
    @Published private(set) var cowabungaWallpapers: [CowabungaWallpaper] = []
    @Published var selectedCollection: String = "All"
    @Published var exploreCategory: String = "Кастом"
    @Published var exploreSearch: String = ""
    @Published var isLoadingExplore: Bool = false
    @Published var activePreview: PosterAsset?
    @Published var statusMessage: String?

    private let repository: PosterRepository

    init(repository: PosterRepository) {
        self.repository = repository
        Task {
            await reload()
            await loadCowabungaCatalog()
        }
    }

    var collections: [String] {
        let names = Set(posters.map(\.collection))
        return ["All"] + names.sorted()
    }

    var filteredPosters: [PosterAsset] {
        posters.filter { item in
            let matchesCollection = selectedCollection == "All" || item.collection == selectedCollection
            return matchesCollection
        }
    }

    var filteredExploreWallpapers: [CowabungaWallpaper] {
        cowabungaWallpapers.filter { item in
            let matchesCategory = item.category == exploreCategory
            let trimmed = exploreSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesSearch = trimmed.isEmpty || item.title.lowercased().contains(trimmed)
            return matchesCategory && matchesSearch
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
        let normalizedData = uiImage.pngData() ?? data
        let ratio = uiImage.size.height > 0 ? uiImage.size.width / uiImage.size.height : 9.0 / 19.5
        let asset = PosterAsset(
            title: title.isEmpty ? "Wallpaper" : title,
            collection: collection,
            imageData: normalizedData,
            aspectRatio: ratio,
            tags: tags
        )
        do {
            try await repository.upsert(asset)
            await reload()
            statusMessage = "Добавлено: \(asset.title)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func resetCollections() async {
        do {
            try await repository.resetCollections()
            selectedCollection = "All"
            await reload()
            statusMessage = "Коллекции сброшены"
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
            statusMessage = "Удалено: \(asset.title)"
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
        statusMessage = "Сохранено в Фото: \(asset.title)"
    }

    func loadCowabungaCatalog() async {
        isLoadingExplore = true
        defer { isLoadingExplore = false }

        guard let pageURL = URL(string: "https://cowabunga.app") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: pageURL)
            let html = String(data: data, encoding: .utf8) ?? ""
            let parsed = parseWallpaperURLs(from: html, baseURL: pageURL)
            if !parsed.isEmpty {
                cowabungaWallpapers = parsed
            } else {
                cowabungaWallpapers = fallbackCowabungaList()
            }
        } catch {
            cowabungaWallpapers = fallbackCowabungaList()
            statusMessage = "Используется кэш каталога Cowabunga"
        }
    }

    func importFromCowabunga(_ item: CowabungaWallpaper) async {
        isLoadingExplore = true
        defer { isLoadingExplore = false }
        do {
            let (data, _) = try await URLSession.shared.data(from: item.imageURL)
            await importImageData(
                data,
                title: item.title,
                collection: "Cowabunga \(item.category)",
                tags: ["cowabunga", item.category.lowercased()]
            )
        } catch {
            statusMessage = PosterStorageError.networkFailed(error.localizedDescription).localizedDescription
        }
    }

    private func parseWallpaperURLs(from html: String, baseURL: URL) -> [CowabungaWallpaper] {
        let pattern = #"(?:https?://[^\s"'<>]+|/[^\s"'<>]+)\.(?:png|jpg|jpeg|webp)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return []
        }
        let range = NSRange(html.startIndex..., in: html)
        let matches = regex.matches(in: html, range: range)
        var seen = Set<String>()
        var result: [CowabungaWallpaper] = []

        for (index, match) in matches.enumerated() {
            guard let swiftRange = Range(match.range, in: html) else { continue }
            let raw = String(html[swiftRange])
            let resolvedURL: URL?
            if raw.hasPrefix("http") {
                resolvedURL = URL(string: raw)
            } else {
                resolvedURL = URL(string: raw, relativeTo: baseURL)?.absoluteURL
            }
            guard let url = resolvedURL, !seen.contains(url.absoluteString) else { continue }
            seen.insert(url.absoluteString)
            let cat = index % 2 == 0 ? "Кастом" : "Apple"
            let name = url.deletingPathExtension().lastPathComponent
                .replacingOccurrences(of: "-", with: " ")
                .replacingOccurrences(of: "_", with: " ")
                .capitalized
            result.append(
                CowabungaWallpaper(
                    id: url.absoluteString,
                    title: name.isEmpty ? "Wallpaper \(index + 1)" : name,
                    category: cat,
                    imageURL: url
                )
            )
            if result.count >= 40 { break }
        }
        return result
    }

    private func fallbackCowabungaList() -> [CowabungaWallpaper] {
        [
            CowabungaWallpaper(
                id: "cowabunga-custom-1",
                title: "Cowabunga Depth Custom 01",
                category: "Кастом",
                imageURL: URL(string: "https://cowabunga.app/wallpapers/custom_01.png")!
            ),
            CowabungaWallpaper(
                id: "cowabunga-apple-1",
                title: "Cowabunga iOS 27 Glass Dark",
                category: "Apple",
                imageURL: URL(string: "https://cowabunga.app/wallpapers/apple_01.png")!
            )
        ]
    }
}
