//
//  HelpView.swift
//  Hugo
//
//  Created by Sebastian Nielsen on 07/08/2026.
//

import OSLog
import SwiftUI

struct HelpView: View {
    private enum ContentState {
        case loading
        case loaded(document: HelpDocument)
        case unavailable
    }

    /// How the page is shown. A sheet gets its own navigation bar with a
    /// close button. A pushed page uses the navigation stack it is pushed
    /// onto, so its back button closes it.
    enum Presentation {
        case sheet
        case pushed
    }

    @Environment(\.dismiss) private var dismiss

    private let resourceName: String
    private let bundle: Bundle
    private let presentation: Presentation

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var state: ContentState = .loading
    @State private var titleHeight: CGFloat = 0
    @State private var showsBarTitle = false

    /// Side margins narrow at accessibility text sizes, so more words fit on a line.
    private var sideMargin: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? HugoLayout.Spacing.spacious : HugoLayout.Spacing.roomy
    }

    private var loadID: String {
        "\(bundle.bundleURL.path)|\(resourceName)"
    }

    init(
        for resourceName: String,
        bundle: Bundle = .main,
        presentation: Presentation = .sheet
    ) {
        self.resourceName = resourceName
        self.bundle = bundle
        self.presentation = presentation
    }

    var body: some View {
        switch presentation {
        case .sheet:
            NavigationStack {
                page
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(role: .close) {
                                dismiss()
                            }
                        }
                    }
            }

        case .pushed:
            page
                .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var page: some View {
        Group {
            switch state {
            case .loading:
                ProgressView()

            case .loaded(let document):
                loadedPage(document)

            case .unavailable:
                ContentUnavailableView(
                    "help.unavailable.title",
                    systemImage: "questionmark.circle",
                    description: Text("help.unavailable.description")
                )
            }
        }
        .background(Color(.systemGroupedBackground))
        .task(id: loadID) {
            await loadContent()
        }
    }

    @ViewBuilder
    private func loadedPage(_ document: HelpDocument) -> some View {
        let scrollView = ScrollView {
            HelpDocumentView(document: document, titleHeight: $titleHeight)
                .padding(.horizontal, sideMargin)
                .padding(.vertical, HugoLayout.Spacing.regular)
                .readableContentWidth()
        }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top > titleHeight
        } action: { _, isPastTitle in
            withAnimation(Motion.value) {
                showsBarTitle = isPastTitle
            }
        }

        if let title = document.title {
            scrollView.editorialNavigationTitle(title, isVisible: showsBarTitle)
        } else {
            scrollView
        }
    }

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Hugo",
        category: "Help"
    )

    private func loadContent() async {
        state = .loading

        guard
            let url = bundle.url(
                forResource: resourceName,
                withExtension: "md"
            )
        else {
            Self.logger.error("Help resource not found: \(resourceName, privacy: .public)")
            state = .unavailable
            return
        }

        do {
            let document = try await Task.detached(priority: .utility) {
                try Task.checkCancellation()

                let content = try String(
                    contentsOf: url,
                    encoding: .utf8
                )
                return HelpDocumentParser.parse(content)
            }.value

            try Task.checkCancellation()
            state = .loaded(document: document)
        } catch is CancellationError {
            // The sheet was dismissed or its identity changed. Do nothing
        } catch {
            Self.logger.error(
                "Unable to parse help resource \(resourceName, privacy: .public): \(error.localizedDescription, privacy: .public)"
            )
            state = .unavailable
        }
    }
}

#Preview {
    HelpView(for: "RoundingRule")
}
