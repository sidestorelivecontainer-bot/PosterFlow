import Foundation
import CoreGraphics

struct PosterAsset: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var title: String
    var collection: String
    var imageData: Data
    var aspectRatio: CGFloat
    var tags: [String]
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        collection: String = "Default",
        imageData: Data,
        aspectRatio: CGFloat = 9.0 / 19.5,
        tags: [String] = [],
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.collection = collection
        self.imageData = imageData
        self.aspectRatio = aspectRatio
        self.tags = tags
        self.createdAt = createdAt
    }
}

struct CowabungaWallpaper: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let category: String
    let imageURL: URL
}

enum PosterStorageError: LocalizedError, Sendable {
    case directoryUnavailable
    case invalidImageData
    case exportFailed(String)
    case networkFailed(String)

    var errorDescription: String? {
        switch self {
        case .directoryUnavailable:
            return "Application support directory is unavailable."
        case .invalidImageData:
            return "Unable to decode image buffer."
        case .exportFailed(let reason):
            return "Export failed: \(reason)"
        case .networkFailed(let reason):
            return "Network error: \(reason)"
        }
    }
}
