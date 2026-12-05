import SwiftUI

struct ExploreTabView: View {
    @ObservedObject var viewModel: PocketCatalogViewModel

    private let segments = ["Кастом", "Apple"]
    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Picker("Категория", selection: $viewModel.exploreSegment) {
                    ForEach(segments, id: \.self) { seg in
                        Text(seg).tag(seg)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if viewModel.isLoadingExplore && viewModel.filteredCowabunga.isEmpty {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(viewModel.filteredCowabunga) { entry in
                                VStack(alignment: .leading, spacing: 8) {
                                    AsyncImage(url: entry.imageURL) { phase in
                                        switch phase {
                                        case .success(let img):
                                            img.resizable().scaledToFill()
                                        case .failure:
                                            ZStack {
                                                Color.secondary.opacity(0.15)
                                                Image(systemName: "photo").foregroundStyle(.secondary)
                                            }
                                        default:
                                            ZStack {
                                                Color.secondary.opacity(0.1)
                                                ProgressView()
                                            }
                                        }
                                    }
                                    .frame(height: 210)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                    Text(entry.title)
                                        .font(.subheadline.weight(.medium))
                                        .lineLimit(1)

                                    Button {
                                        Task { await viewModel.importCowabunga(entry) }
                                    } label: {
                                        Text("Импортировать")
                                            .font(.caption.weight(.semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 7)
                                            .background(Color.blue.opacity(0.15), in: Capsule())
                                            .foregroundStyle(.blue)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 28)
                    }
                }
            }
            .navigationTitle("Исследуйте")
            .searchable(text: $viewModel.exploreQuery, prompt: "Поиск")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.fetchCowabunga() }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .foregroundStyle(.blue)
                    }
                }
            }
            .refreshable {
                await viewModel.fetchCowabunga()
            }
        }
    }
}
