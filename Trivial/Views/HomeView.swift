//
//  HomeView.swift
//  Trivial
//
//  Home screen: "Trivial Clásico" at the top, then "Mis Trivials" with
//  any user-created packs and a create button.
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
    @State private var packToRename: TriviaPack? = nil
    @State private var packToDelete: TriviaPack? = nil
    @State private var renameText        = ""

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    header

                    // ── Trivial Clásico ──────────────────────────────────
                    packSection(title: "Trivial Clásico") {
                        packCard(store.classicPack)
                    }

                    // ── Mis Trivials ─────────────────────────────────────
                    packSection(title: "Mis Trivials") {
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
                                            Label("Renombrar", systemImage: "pencil")
                                        }
                                        Divider()
                                        Button(role: .destructive) {
                                            packToDelete = pack
                                        } label: {
                                            Label("Eliminar", systemImage: "trash")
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
        .sheet(isPresented: $showCreation) {
            TriviaCreationView { name, cats, type in
                store.createPack(name: name, categoryNames: cats, packType: type)
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.quesoTrivia, .json],
            allowsMultipleSelection: false
        ) { result in
            guard case .success(let urls) = result, let url = urls.first else { return }
            onImportFile?(url)
        }
        .alert("Renombrar trivial", isPresented: Binding(
            get: { packToRename != nil },
            set: { if !$0 { packToRename = nil } }
        )) {
            TextField("Nombre", text: $renameText)
            Button("Guardar") {
                let name = renameText.trimmingCharacters(in: .whitespaces)
                if !name.isEmpty, let pack = packToRename {
                    store.rename(packID: pack.id, to: name)
                }
                packToRename = nil
            }
            Button("Cancelar", role: .cancel) { packToRename = nil }
        }
        .alert("Eliminar trivial", isPresented: Binding(
            get: { packToDelete != nil },
            set: { if !$0 { packToDelete = nil } }
        )) {
            Button("Eliminar", role: .destructive) {
                if let pack = packToDelete {
                    store.delete(packID: pack.id)
                    questionStore.deleteAll(forPackID: pack.id)
                }
                packToDelete = nil
            }
            Button("Cancelar", role: .cancel) { packToDelete = nil }
        } message: {
            if let pack = packToDelete {
                Text("¿Eliminar \"\(pack.name)\"? Esta acción no se puede deshacer.")
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Quesitos")
                .font(.largeTitle.bold())
                .foregroundStyle(AppTheme.primaryText)
            Text("Elige un trivial para jugar")
                .font(.headline)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .padding(.top, 20)
    }

    private func packSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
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
                    Text(pack.name)
                        .font(.title3.bold())
                        .foregroundStyle(AppTheme.primaryText)
                    if !pack.subtitle.isEmpty {
                        Text(pack.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineLimit(2)
                    }
                    if !pack.isBuiltIn {
                        Text(pack.packType == .classicBased ? "Basado en el clásico" : "Personalizado")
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
        .accessibilityLabel(pack.name)
    }

    // MARK: - Empty state

    private var emptyCustomState: some View {
        Text("Aún no has creado ningún trivial")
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
                Text("Crear nuevo trivial")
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
        .accessibilityLabel("Crear nuevo trivial")
    }

    private var importButton: some View {
        Button { showFileImporter = true } label: {
            HStack(spacing: 10) {
                Image(systemName: "square.and.arrow.down.fill")
                    .font(.title3)
                Text("Importar trivial")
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
        .accessibilityLabel("Importar trivial")
    }
}
