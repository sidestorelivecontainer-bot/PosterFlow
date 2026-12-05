import SwiftUI
import UniformTypeIdentifiers

struct PosterFlowRootView: View {
    @StateObject private var viewModel: PosterCatalogViewModel
    @State private var isImporterPresented = false

    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 14)
    ]

    init(viewModel: PosterCatalogViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                collectionBar
                posterGrid
            }
            .navigationTitle("PosterFlow")
            .searchable(text: $viewModel.searchQuery, prompt: "Search title or tag")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isImporterPresented = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [.image],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .sheet(item: $viewModel.activePreview) { poster in
                PosterPreviewSheet(poster: poster, viewModel: viewModel)
            }
            .overlay(alignment: .bottom) {
                if let message = viewModel.statusMessage {
                    Text(message)
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.bottom, 12)
                }
            }
        }
    }

    private var collectionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.collections, id: \.self) { name in
                    let active = viewModel.selectedCollection == name
                    Button(name) {
                        viewModel.selectedCollection = name
                    }
                    .font(.subheadline.weight(active ? .semibold : .regular))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(active ? Color.accentColor : Color.secondary.opacity(0.15), in: Capsule())
                    .foregroundStyle(active ? .white : .primary)
                }
            }
            .padding(.horizontal)
        }
    }

    private var posterGrid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(viewModel.filteredPosters) { poster in
                    PosterTileView(poster: poster)
                        .onTapGesture {
                            viewModel.activePreview = poster
                        }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        Task {
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }
            if let data = try? Data(contentsOf: url) {
                let title = url.deletingPathExtension().lastPathComponent
                await viewModel.importImageData(data, title: title, collection: "Imported")
            }
        }
    }
}
