import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct HomeTabView: View {
    @ObservedObject var viewModel: PocketCatalogViewModel
    @State private var showFilePicker = false
    @State private var showSettings = false
    @State private var photoPickerItem: PhotosPickerItem?

    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 14)
    ]

    private var supportedImportTypes: [UTType] {
        var types: [UTType] = [.item, .data, .image, .archive]
        if let tendies = UTType(filenameExtension: "tendies") {
            types.insert(tendies, at: 0)
        }
        return types
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.secondary)
                        Text("ВЕРСИЯ 3.2.2 (BETA 3)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 10) {
                        Button {
                            showFilePicker = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "doc.badge.plus")
                                    .font(.title3.weight(.semibold))
                                Text("Выбрать Tendies")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color.green.opacity(0.18), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(Color.green.opacity(0.85))
                        }

                        PhotosPicker(selection: $photoPickerItem, matching: .images) {
                            HStack(spacing: 8) {
                                Image(systemName: "photo.on.rectangle")
                                Text("Выбрать из Фотоплёнки")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.primary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "hammer.fill")
                                .foregroundStyle(.secondary)
                            Text("ДЕЙСТВИЯ")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }

                        Button {
                            openWallpaperPosterBoard()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "sparkles.rectangle.stack.fill")
                                    .font(.title3)
                                Text("Открыть обои / PosterBoard")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Color.blue.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.blue)
                        }

                        Button {
                            Task {
                                await viewModel.resetCollections()
                                openWallpaperPosterBoard()
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.counterclockwise.circle.fill")
                                    .font(.title3)
                                Text("Сбросить коллекции")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.red)
                        }
                    }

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
                                .background(active ? Color.blue : Color.secondary.opacity(0.14), in: Capsule())
                                .foregroundStyle(active ? .white : .primary)
                            }
                        }
                    }

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(viewModel.filteredWallpapers) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                if let first = item.frameDatas.first, let uiImage = UIImage(data: first) {
                                    ZStack(alignment: .topTrailing) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(height: 220)
                                            .frame(maxWidth: .infinity)
                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                        if item.isAnimated {
                                            Text("ANIM")
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 3)
                                                .background(.black.opacity(0.65), in: Capsule())
                                                .foregroundStyle(.white)
                                                .padding(8)
                                        }
                                    }
                                }
                                Text(item.title)
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                Text(item.collection)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .onTapGesture {
                                viewModel.activeWallpaper = item
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .navigationTitle("Pocket Poster")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Image(systemName: "safari.fill")
                        .foregroundStyle(.blue)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(.blue)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsModalView(viewModel: viewModel)
            }
            .fileImporter(
                isPresented: $showFilePicker,
                allowedContentTypes: supportedImportTypes,
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first {
                        Task { await viewModel.importTendiesFile(from: url) }
                    } else {
                        viewModel.statusBanner = "Файл не выбран"
                    }
                case .failure(let error):
                    viewModel.statusBanner = "Ошибка выбора: \(error.localizedDescription)"
                }
            }
            .onChange(of: photoPickerItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        await viewModel.importPhotoData(data, title: "Photo Tendies")
                    }
                    photoPickerItem = nil
                }
            }
            .sheet(item: $viewModel.activeWallpaper) { item in
                TendiesPreviewSheet(item: item, viewModel: viewModel)
            }
        }
    }

    private func openWallpaperPosterBoard() {
        let candidates = [
            "App-Prefs:Wallpaper",
            "prefs:root=Wallpaper",
            UIApplication.openSettingsURLString
        ]
        for raw in candidates {
            if let url = URL(string: raw), UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
                return
            }
        }
    }
}
