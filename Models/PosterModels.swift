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

enum PosterStorageError: LocalizedError, Sendable {
    case directoryUnavailable
    case invalidImageData
    case exportFailed(String)

    var errorDescription: String? {
        switch self {
        case .directoryUnavailable:
            return "Application support directory is unavailable."
        case .invalidImageData:
            return "Unable to decode image buffer."
        case .exportFailed(let reason):
            return "Export failed: \(reason)"
        }
    }
}
