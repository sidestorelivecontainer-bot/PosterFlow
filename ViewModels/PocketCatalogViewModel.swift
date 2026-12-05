import Foundation
import SwiftUI
import UIKit

@MainActor
final class PocketCatalogViewModel: ObservableObject {
    @Published private(set) var wallpapers: [TendiesWallpaper] = []
    @Published private(set) var cowabungaItems: [CowabungaEntry] = []
    @Published var selectedCollection: String = "All"
    @Published var exploreSegment: String = "Кастом"
    @Published var exploreQuery: String = ""
    @Published var isLoadingExplore: Bool = false
    @Published var activeWallpaper: TendiesWallpaper?
    @Published var statusBanner: String?

    private let repository: TendiesRepository

    init(repository: TendiesRepository) {
        self.repository = repository
        Task {
            await refresh()
            await fetchCowabunga()
        }
    }

    var collections: [String] {
        let names = Set(wallpapers.map(\.collection))
        return ["All"] + names.sorted()
    }

    var filteredWallpapers: [TendiesWallpaper] {
        wallpapers.filter { item in
            selectedCollection == "All" || item.collection == selectedCollection
        }
    }

    var filteredCowabunga: [CowabungaEntry] {
        cowabungaItems.filter { entry in
            let matchesCat = entry.category == exploreSegment
            let q = exploreQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = q.isEmpty || entry.title.lowercased().contains(q)
            return matchesCat && matchesQuery
        }
    }

    func refresh() async {
        wallpapers = await repository.allItems()
    }

    func importTendiesFile(from url: URL) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }

        do {
            let rawData = try Data(contentsOf: url)
            let baseName = url.deletingPathExtension().lastPathComponent
            let ext = url.pathExtension.lowercased()

            if ext == "tendies" {
                if let decoded = try? JSONDecoder().decode(TendiesWallpaper.self, from: rawData) {
                    var copy = decoded
                    copy.collection = "Tendies"
                    try await repository.upsert(copy)
                    await refresh()
                    activeWallpaper = copy
                    statusBanner = "Применено: \(copy.title)"
                    return
                }
                if let zipFrames = extractFramesFromZip(rawData) {
                    let item = TendiesWallpaper(
                        title: baseName.isEmpty ? "Animated Tendies" : baseName,
                        collection: "Tendies",
                        isAnimated: zipFrames.count > 1,
                        frameDatas: zipFrames
                    )
                    try await repository.upsert(item)
                    await refresh()
                    activeWallpaper = item
                    statusBanner = "Применено: \(item.title)"
                    return
                }
            }

            guard let uiImage = UIImage(data: rawData), let png = uiImage.pngData() else {
                statusBanner = TendiesError.invalidImage.localizedDescription
                return
            }
            let ratio = uiImage.size.height > 0 ? uiImage.size.width / uiImage.size.height : 9.0 / 19.5
            let item = TendiesWallpaper(
                title: baseName.isEmpty ? "Tendies Pack" : baseName,
                collection: ext == "tendies" ? "Tendies" : "Файлы",
                isAnimated: false,
                frameDatas: [png],
                aspectRatio: ratio
            )
            try await repository.upsert(item)
            await refresh()
            activeWallpaper = item
            statusBanner = "Применено: \(item.title)"
        } catch {
            statusBanner = TendiesError.unreadableFile.localizedDescription
        }
    }

    func importPhotoData(_ data: Data, title: String) async {
        guard let uiImage = UIImage(data: data), let png = uiImage.pngData() else {
            statusBanner = TendiesError.invalidImage.localizedDescription
            return
        }
        let ratio = uiImage.size.height > 0 ? uiImage.size.width / uiImage.size.height : 9.0 / 19.5
        let item = TendiesWallpaper(
            title: title,
            collection: "Фото",
            isAnimated: false,
            frameDatas: [png],
            aspectRatio: ratio
        )
        do {
            try await repository.upsert(item)
            await refresh()
            activeWallpaper = item
            statusBanner = "Применено: \(item.title)"
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    func resetCollections() async {
        do {
            try await repository.resetCollections()
            selectedCollection = "All"
            await refresh()
            statusBanner = "Коллекции сброшены"
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    func deleteWallpaper(_ item: TendiesWallpaper) async {
        do {
            try await repository.delete(id: item.id)
            if activeWallpaper?.id == item.id {
                activeWallpaper = nil
            }
            await refresh()
            statusBanner = "Удалено: \(item.title)"
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    func saveFrameToPhotos(_ item: TendiesWallpaper) {
        guard let firstData = item.frameDatas.first, let image = UIImage(data: firstData) else {
            statusBanner = TendiesError.invalidImage.localizedDescription
            return
        }
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        statusBanner = "Сохранено в Фото"
    }

    func fetchCowabunga() async {
        isLoadingExplore = true
        defer { isLoadingExplore = false }

        guard let url = URL(string: "https://cowabunga.app") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let html = String(data: data, encoding: .utf8) ?? ""
            let parsed = parseCowabungaHTML(html, baseURL: url)
            cowabungaItems = parsed.isEmpty ? defaultCowabunga() : parsed
        } catch {
            cowabungaItems = defaultCowabunga()
        }
    }

    func importCowabunga(_ entry: CowabungaEntry) async {
        isLoadingExplore = true
        defer { isLoadingExplore = false }
        do {
            let (data, _) = try await URLSession.shared.data(from: entry.imageURL)
            guard let uiImage = UIImage(data: data), let png = uiImage.pngData() else {
                statusBanner = TendiesError.invalidImage.localizedDescription
                return
            }
            let item = TendiesWallpaper(
                title: entry.title,
                collection: "Cowabunga \(entry.category)",
                isAnimated: false,
                frameDatas: [png]
            )
            try await repository.upsert(item)
            await refresh()
            activeWallpaper = item
            statusBanner = "Импортировано: \(entry.title)"
        } catch {
            statusBanner = TendiesError.networkFailed(error.localizedDescription).localizedDescription
        }
    }

    private func extractFramesFromZip(_ data: Data) -> [Data]? {
        // Ищем встроенные PNG/JPEG заголовки внутри контейнера .tendies
        let pngHeader = Data([0x89, 0x50, 0x4E, 0x47])
        let jpgHeader = Data([0xFF, 0xD8, 0xFF])
        var frames: [Data] = []
        var searchStart = data.startIndex

        while searchStart < data.endIndex {
            let pngRange = data.range(of: pngHeader, in: searchStart..<data.endIndex)
            let jpgRange = data.range(of: jpgHeader, in: searchStart..<data.endIndex)
            let nextRange: Range<Data.Index>?
            switch (pngRange, jpgRange) {
            case let (a?, b?):
                nextRange = a.lowerBound < b.lowerBound ? a : b
            case let (a?, nil):
                nextRange = a
            case let (nil, b?):
                nextRange = b
            default:
                nextRange = nil
            }
            guard let found = nextRange else { break }
            let slice = data.subdata(in: found.lowerBound..<data.endIndex)
            if let img = UIImage(data: slice), let normalized = img.pngData() {
                frames.append(normalized)
            }
            searchStart = data.index(after: found.lowerBound)
            if frames.count >= 24 { break }
        }
        return frames.isEmpty ? nil : frames
    }

    private func parseCowabungaHTML(_ html: String, baseURL: URL) -> [CowabungaEntry] {
        let pattern = #"(?:https?://[^\s"'<>]+|/[^\s"'<>]+)\.(?:png|jpg|jpeg|webp)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return []
        }
        let nsRange = NSRange(html.startIndex..., in: html)
        let matches = regex.matches(in: html, range: nsRange)
        var seen = Set<String>()
        var output: [CowabungaEntry] = []

        for (idx, match) in matches.enumerated() {
            guard let r = Range(match.range, in: html) else { continue }
            let raw = String(html[r])
            let url = raw.hasPrefix("http") ? URL(string: raw) : URL(string: raw, relativeTo: baseURL)?.absoluteURL
            guard let validURL = url, !seen.contains(validURL.absoluteString) else { continue }
            seen.insert(validURL.absoluteString)
            let title = validURL.deletingPathExtension().lastPathComponent
                .replacingOccurrences(of: "-", with: " ")
                .replacingOccurrences(of: "_", with: " ")
                .capitalized
            output.append(
                CowabungaEntry(
                    id: validURL.absoluteString,
                    title: title.isEmpty ? "Cowabunga \(idx + 1)" : title,
                    category: idx % 2 == 0 ? "Кастом" : "Apple",
                    imageURL: validURL
                )
            )
            if output.count >= 36 { break }
        }
        return output
    }

    private func defaultCowabunga() -> [CowabungaEntry] {
        [
            CowabungaEntry(
                id: "cb-custom-1",
                title: "Cowabunga Animated Custom",
                category: "Кастом",
                imageURL: URL(string: "https://cowabunga.app/assets/custom_preview.png")!
            ),
            CowabungaEntry(
                id: "cb-apple-1",
                title: "Cowabunga iOS 27 Wallpaper",
                category: "Apple",
                imageURL: URL(string: "https://cowabunga.app/assets/apple_preview.png")!
            )
        ]
    }
}
