import Foundation

actor PosterRepository {
    private let fileManager: FileManager
    private let indexURL: URL
    private var assets: [UUID: PosterAsset] = [:]

    init(fileManager: FileManager = .default) throws {
        self.fileManager = fileManager
        guard let baseDir = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw PosterStorageError.directoryUnavailable
        }
        let appDir = baseDir.appendingPathComponent("PosterFlow", isDirectory: true)
        try fileManager.createDirectory(at: appDir, withIntermediateDirectories: true)
        self.indexURL = appDir.appendingPathComponent("posters.json")
        try loadFromDisk()
    }

    func allAssets() -> [PosterAsset] {
        assets.values.sorted { $0.createdAt > $1.createdAt }
    }

    func upsert(_ asset: PosterAsset) throws {
        assets[asset.id] = asset
        try persistToDisk()
    }

    func remove(id: UUID) throws {
        assets.removeValue(forKey: id)
        try persistToDisk()
    }

    func resetCollections(defaultName: String = "Default") throws {
        for (key, var item) in assets {
            item.collection = defaultName
            assets[key] = item
        }
        try persistToDisk()
    }

    func clearAll() throws {
        assets.removeAll()
        try persistToDisk()
    }

    private func loadFromDisk() throws {
        guard fileManager.fileExists(atPath: indexURL.path) else {
            assets = [:]
            return
        }
        let data = try Data(contentsOf: indexURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode([PosterAsset].self, from: data)
        assets = Dictionary(uniqueKeysWithValues: decoded.map { ($0.id, $0) })
    }

    private func persistToDisk() throws {
        let sorted = allAssets()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(sorted)
        try data.write(to: indexURL, options: .atomic)
    }
}
