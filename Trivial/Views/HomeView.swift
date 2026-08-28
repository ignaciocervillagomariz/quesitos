//
//  HomeView.swift
//  Trivial
//
//  Home screen: Classic Trivia card at the top, My Trivials section below.
//

import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {

    let store: TriviaStore
    let questionStore: CustomQuestionStore
    let onSelect: (TriviaPack) -> Void
    var onImportFile: ((URL) -> Void)? = nil

    @State private var showCreation      = false
    @State private var showFileImporter  = false
    @State private var showSettings      = false
    @State private var packToRename: TriviaPack? = nil
    @State private var packToDelete: TriviaPack? = nil
    @State private var renameText        = ""

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    header

                    packSection(title: "CLASSIC TRIVIA") {
                        packCard(store.classicPack)
                    }

                    packSection(title: "MY TRIVIALS") {
                        if store.customPacks.isEmpty {
                            emptyCustomState
                        } else {
                            ForEach(store.customPacks) { pack in
                                packCard(pack)
                                    .contextMenu {
                                        Button {
                                            renameText   = pack.name
                                            packToRename = pack
                                        } label: {
                                            Label("Rename", systemImage: "pencil")
                                        }
                                        Divider()
                                        Button(role: .destructive) {
                                            packToDelete = pack
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }

                        createButton
                        importButton
                    }
                }
                .padding(24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
        }
        .sheet(isPresented: $showCreation) {
            TriviaCreationView { name, cats, type in
                store.createPack(name: name, categoryNames: cats, packType: type)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.quesoTrivia, .json],
            allowsMultipleSelection: false
        ) { result in
            guard case .success(let urls) = result, let url = urls.first else { return }
            onImportFile?(url)
        }
        .alert("Rename trivia", isPresented: Binding(
            get: { packToRename != nil },
            set: { if !$0 { packToRename = nil } }
        )) {
            TextField("Name", text: $renameText)
            Button("Save") {
                let name = renameText.trimmingCharacters(in: .whitespaces)
                if !name.isEmpty, let pack = packToRename {
                    store.rename(packID: pack.id, to: name)
                }
                packToRename = nil
            }
            Button("Cancel", role: .cancel) { packToRename = nil }
        }
        .alert("Delete trivia", isPresented: Binding(
            get: { packToDelete != nil },
            set: { if !$0 { packToDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let pack = packToDelete {
                    store.delete(packID: pack.id)
                    questionStore.deleteAll(forPackID: pack.id)
                }
                packToDelete = nil
            }
            Button("Cancel", role: .cancel) { packToDelete = nil }
        } message: {
            if let pack = packToDelete {
                Text("Delete \"\(pack.name)\"? This action cannot be undone.")
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Quesitos")
                .font(.largeTitle.bold())
                .foregroundStyle(AppTheme.primaryText)
            Text("Choose a trivia to play")
                .font(.headline)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .padding(.top, 20)
    }

    private func packSection<Content: View>(
        title: LocalizedStringKey,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .textCase(.uppercase)
                .font(.caption.bold())
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.2)
            content()
        }
    }

    // MARK: - Pack card

    private func packCard(_ pack: TriviaPack) -> some View {
        Button { onSelect(pack) } label: {
            HStack(spacing: 16) {
                Image(systemName: pack.iconName)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(Color.white.opacity(0.15), in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(LocalizedStringKey(pack.name))
                        .font(.title3.bold())
                        .foregroundStyle(AppTheme.primaryText)
                    if !pack.subtitle.isEmpty {
                        Text(LocalizedStringKey(pack.subtitle))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineLimit(2)
                    }
                    if !pack.isBuiltIn {
                        Text(pack.packType == .classicBased ? "Based on the classic" : "Custom")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText.opacity(0.7))
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(AppTheme.cardBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(pack.isBuiltIn
            ? Text(LocalizedStringKey(pack.name))
            : Text(verbatim: pack.name)
        )
    }

    // MARK: - Empty state

    private var emptyCustomState: some View {
        Text("You haven't created any trivia yet")
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondaryText)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
    }

    // MARK: - Action buttons

    private var createButton: some View {
        Button { showCreation = true } label: {
            HStack(spacing: 10) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                Text("Create new trivia")
                    .font(.headline)
            }
            .foregroundStyle(AppTheme.secondaryText)
            .frame(maxWidth: .infinity)
            .padding(18)
            .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [5]))
                    .foregroundStyle(AppTheme.cardBorder)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Create new trivia")
    }

    private var importButton: some View {
        Button { showFileImporter = true } label: {
            HStack(spacing: 10) {
                Image(systemName: "square.and.arrow.down.fill")
                    .font(.title3)
                Text("Import trivia")
                    .font(.headline)
            }
            .foregroundStyle(AppTheme.secondaryText)
            .frame(maxWidth: .infinity)
            .padding(18)
            .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [5]))
                    .foregroundStyle(AppTheme.cardBorder)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Import trivia")
    }
}
