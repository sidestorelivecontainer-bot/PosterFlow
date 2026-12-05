import SwiftUI
import UIKit

struct PosterTileView: View {
    let poster: PosterAsset

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let uiImage = UIImage(data: poster.imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            Text(poster.title)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
            Text(poster.collection)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
