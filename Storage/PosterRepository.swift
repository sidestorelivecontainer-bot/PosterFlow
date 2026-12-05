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

    func batchReassignCollection(from source: String, to target: String) throws -> Int {
        var mutatedCount = 0
        for (key, var item) in assets where item.collection == source {
            item.collection = target
            assets[key] = item
            mutatedCount += 1
        }
        if mutatedCount > 0 {
            try persistToDisk()
        }
        return mutatedCount
    }

    func exportArchive(to destinationURL: URL) throws {
        do {
            let payload = allAssets()
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(payload)
            try data.write(to: destinationURL, options: .atomic)
        } catch {
            throw PosterStorageError.exportFailed(error.localizedDescription)
        }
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
