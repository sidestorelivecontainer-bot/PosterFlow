import SwiftUI

struct PocketMainView: View {
    @ObservedObject var viewModel: PocketCatalogViewModel
    @State private var tabIndex: Int = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $tabIndex) {
                HomeTabView(viewModel: viewModel)
                    .tabItem {
                        Label("Главная", systemImage: "house.fill")
                    }
                    .tag(0)

                ExploreTabView(viewModel: viewModel)
                    .tabItem {
                        Label("Исследуйте", systemImage: "safari.fill")
                    }
                    .tag(1)
            }

            if let banner = viewModel.statusBanner {
                Text(banner)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 64)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            if viewModel.statusBanner == banner {
                                viewModel.statusBanner = nil
                            }
                        }
                    }
            }
        }
    }
}
