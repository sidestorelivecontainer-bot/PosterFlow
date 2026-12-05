import SwiftUI

@main
struct PosterFlowApp: App {
    @StateObject private var viewModel: PosterCatalogViewModel

    init() {
        do {
            let repo = try PosterRepository()
            _viewModel = StateObject(wrappedValue: PosterCatalogViewModel(repository: repo))
        } catch {
            fatalError("Failed to initialize PosterRepository: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup {
            PosterFlowRootView(viewModel: viewModel)
        }
    }
}
