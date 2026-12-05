import Foundation

actor TendiesRepository {
    private let fileManager: FileManager
    private let storeURL: URL
    private var items: [UUID: TendiesWallpaper] = [:]

    init(fileManager: FileManager = .default) throws {
        self.fileManager = fileManager
        guard let baseDir = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw TendiesError.directoryUnavailable
        }
        let appDir = baseDir.appendingPathComponent("PosterFlow", isDirectory: true)
        try fileManager.createDirectory(at: appDir, withIntermediateDirectories: true)
        self.storeURL = appDir.appendingPathComponent("tendies_library.json")
        try load()
    }

    func allItems() -> [TendiesWallpaper] {
        items.values.sorted { $0.createdAt > $1.createdAt }
    }

    func upsert(_ item: TendiesWallpaper) throws {
        items[item.id] = item
        try save()
    }

    func delete(id: UUID) throws {
        items.removeValue(forKey: id)
        try save()
    }

    func resetCollections(to defaultName: String = "Default") throws {
        for (key, var item) in items {
            item.collection = defaultName
            items[key] = item
        }
        try save()
    }

    private func load() throws {
        guard fileManager.fileExists(atPath: storeURL.path) else {
            items = [:]
            return
        }
        let data = try Data(contentsOf: storeURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode([TendiesWallpaper].self, from: data)
        items = Dictionary(uniqueKeysWithValues: decoded.map { ($0.id, $0) })
    }

    private func save() throws {
        let sorted = allItems()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(sorted)
        try data.write(to: storeURL, options: .atomic)
    }
}
