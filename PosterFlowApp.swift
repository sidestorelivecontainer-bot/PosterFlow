import SwiftUI

@main
struct PosterFlowApp: App {
    @StateObject private var viewModel: PocketCatalogViewModel

    init() {
        do {
            let repo = try TendiesRepository()
            _viewModel = StateObject(wrappedValue: PocketCatalogViewModel(repository: repo))
        } catch {
            fatalError("Failed to initialize TendiesRepository: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup {
            PocketMainView(viewModel: viewModel)
        }
    }
}
