//
//  ContentView.swift
//  Trivial
//
//  Root view. Uses AppRoute so classic packs launch the game directly while
//  custom packs open their management screen first.
//

import SwiftUI

// MARK: - Navigation routes

/// Top-level navigation destinations pushed onto the root NavigationStack.
enum AppRoute: Hashable {
    case game(TriviaPack)
    case customDetail(TriviaPack)
}

/// Identifies a category inside a custom pack; used for drill-down within
/// CustomPackDetailView's registered navigationDestination.
struct CategoryRoute: Hashable {
    let pack: TriviaPack
    let category: TriviaCategory
}

// MARK: - Root view

struct ContentView: View {

    @State private var store        = TriviaStore()
    @State private var questionStore = CustomQuestionStore()
    @State private var path: [AppRoute] = []

    private let historyStore  = QuestionHistoryStore()
    private let settingsStore = GameSettingsStore()
    private let importService = TriviaImportService()

    // Import flow state.
    @State private var pendingPackage:    TriviaExportPackage? = nil
    @State private var importPreview:     TriviaImportPreview? = nil
    @State private var resolvedImportName = ""
    @State private var importIsDuplicate  = false
    @State private var showImportPreview  = false
    @State private var importErrorMessage: String? = nil
    @State private var showImportError    = false

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(
                store: store,
                questionStore: questionStore,
                onSelect: { pack in
                    if pack.isBuiltIn {
                        path.append(.game(pack))
                    } else {
                        path.append(.customDetail(pack))
                    }
                },
                onImportFile: { url in processImport(url: url) }
            )
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .game(let pack):
                    GameView(pack: pack, historyStore: historyStore, questionStore: questionStore)
                case .customDetail(let pack):
                    CustomPackDetailView(
                        pack: pack,
                        questionStore: questionStore,
                        historyStore: historyStore
                    ) { packToPlay in
                        path.append(.game(packToPlay))
                    }
                }
            }
        }
        // Handle .queso files opened from Files, AirDrop, etc.
        .onOpenURL { url in processImport(url: url) }
        // Import preview sheet.
        .sheet(isPresented: $showImportPreview) {
            if let preview = importPreview, let package = pendingPackage {
                TriviaImportPreviewView(
                    preview:      preview,
                    isDuplicate:  importIsDuplicate,
                    resolvedName: resolvedImportName
                ) {
                    confirmImport(package: package, name: resolvedImportName)
                } onCancel: {
                    cancelImport()
                }
            }
        }
        // Import error alert.
        .alert("No se puede importar este trivial", isPresented: $showImportError) {
            Button("Aceptar", role: .cancel) { importErrorMessage = nil }
        } message: {
            Text(importErrorMessage ?? "")
        }
    }

    // MARK: - Import pipeline

    private func processImport(url: URL) {
        do {
            let (package, preview) = try importService.validate(url: url)
            let (resolved, isDuplicate) = importService.resolvedName(
                for: preview.packName,
                in: store
            )
            pendingPackage    = package
            importPreview     = preview
            resolvedImportName = resolved
            importIsDuplicate  = isDuplicate
            showImportPreview  = true
        } catch {
            importErrorMessage = error.localizedDescription
            showImportError    = true
        }
    }

    private func confirmImport(package: TriviaExportPackage, name: String) {
        showImportPreview = false
        do {
            try importService.persist(
                package:      package,
                resolvedName: name,
                store:        store,
                questionStore: questionStore,
                settingsStore: settingsStore
            )
        } catch {
            importErrorMessage = error.localizedDescription
            showImportError    = true
        }
        pendingPackage = nil
        importPreview  = nil
    }

    private func cancelImport() {
        showImportPreview = false
        pendingPackage    = nil
        importPreview     = nil
    }
}

#Preview {
    ContentView()
}
