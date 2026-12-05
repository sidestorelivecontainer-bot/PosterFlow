import Foundation
import CoreGraphics

struct TendiesWallpaper: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var title: String
    var collection: String
    var isAnimated: Bool
    var frameDatas: [Data]
    var aspectRatio: CGFloat
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        collection: String = "Default",
        isAnimated: Bool = false,
        frameDatas: [Data],
        aspectRatio: CGFloat = 9.0 / 19.5,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.collection = collection
        self.isAnimated = isAnimated
        self.frameDatas = frameDatas
        self.aspectRatio = aspectRatio
        self.createdAt = createdAt
    }
}

struct CowabungaEntry: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let category: String
    let imageURL: URL
}

enum TendiesError: LocalizedError, Sendable {
    case directoryUnavailable
    case unreadableFile
    case invalidImage
    case networkFailed(String)

    var errorDescription: String? {
        switch self {
        case .directoryUnavailable:
            return "Недоступна директория хранилища."
        case .unreadableFile:
            return "Не удалось прочитать файл .tendies."
        case .invalidImage:
            return "Некорректный формат изображения."
        case .networkFailed(let reason):
            return "Ошибка сети: \(reason)"
        }
    }
}
