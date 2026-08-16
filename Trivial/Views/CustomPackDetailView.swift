//
//  CustomPackDetailView.swift
//  Trivial
//
//  Management screen for user-created trivia packs.
//
//  Classic-based packs:
//    - Six fixed classic categories (not renameable from this screen).
//    - Shows only the count of user-created ("propias") questions per category.
//    - "Jugar" is always enabled because bundled classic questions are available.
//
//  Fully-custom packs:
//    - User-defined categories.
//    - "Jugar" requires at least one question.
//

import SwiftUI

struct CustomPackDetailView: View {

    let pack: TriviaPack
    let questionStore: CustomQuestionStore
    let historyStore: QuestionHistoryStore
    let onPlay: (TriviaPack) -> Void

    @State private var showAddQuestion = false
    @State private var exportErrorMessage: String? = nil
    @State private var showExportError = false

    private let exportService = TriviaExportService()
    private let settingsStore = GameSettingsStore()

    private var customCount: Int {
        questionStore.totalCount(forPackID: pack.id)
    }

    /// Classic-based packs are always playable (bundled questions exist even with 0 custom ones).
    private var isPlayable: Bool {
        pack.packType == .classicBased || customCount > 0
    }

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    statsCard
                    playButton
                    categoriesSection
                }
                .padding(24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(pack.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { showAddQuestion = true } label: {
                        Label("Añadir pregunta", systemImage: "plus")
                    }
                    Divider()
                    Button { buildAndShare() } label: {
                        Label("Compartir trivial", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Compartir trivial")
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Opciones")
            }
        }
        .alert("Error al exportar", isPresented: $showExportError) {
            Button("Aceptar", role: .cancel) { exportErrorMessage = nil }
        } message: {
            Text(exportErrorMessage ?? "")
        }
        .sheet(isPresented: $showAddQuestion) {
            QuestionEditorView(
                categories: pack.categories,
                initialCategory: pack.categories.first,
                existingQuestion: nil
            ) { question in
                questionStore.add(question, packID: pack.id)
            }
        }
        .navigationDestination(for: CategoryRoute.self) { route in
            CategoryQuestionListView(
                pack: route.pack,
                category: route.category,
                questionStore: questionStore,
                historyStore: historyStore
            )
        }
    }

    // MARK: - Stats card

    private var statsCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                switch pack.packType {
                case .classicBased:
                    Text("\(customCount)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.primaryText)
                        .monospacedDigit()
                    Text(customCount == 1 ? "pregunta propia" : "preguntas propias")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                    Text("Incluye las preguntas del Trivial clásico")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText.opacity(0.7))
                        .padding(.top, 2)
                case .fullyCustom:
                    Text("\(customCount)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.primaryText)
                        .monospacedDigit()
                    Text(customCount == 1 ? "pregunta en total" : "preguntas en total")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            Spacer()
        }
        .padding(20)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.cardBorder, lineWidth: 1))
    }

    // MARK: - Play button

    private var playButton: some View {
        VStack(spacing: 8) {
            Button { onPlay(pack) } label: {
                Text("Jugar")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(isPlayable ? AppTheme.backgroundBottom : AppTheme.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        isPlayable ? Color.white : Color.white.opacity(0.15),
                        in: RoundedRectangle(cornerRadius: 14)
                    )
            }
            .buttonStyle(.plain)
            .disabled(!isPlayable)

            if !isPlayable {
                Text("Añade alguna pregunta para empezar a jugar")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Categories section

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PREGUNTAS")
                .font(.caption.bold())
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.2)

            ForEach(pack.categories) { category in
                NavigationLink(value: CategoryRoute(pack: pack, category: category)) {
                    categoryRow(for: category)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Export / share

    private func buildAndShare() {
        let questions = questionStore.questions(forPackID: pack.id)
        let frequency: CustomQuestionFrequency? = pack.packType == .classicBased
            ? settingsStore.settings(for: pack.id).customFrequency
            : nil

        guard let item = exportService.makeQuesoFile(
            pack: pack,
            questions: questions,
            customFrequency: frequency
        ) else {
            exportErrorMessage = "No se ha podido preparar el archivo de exportación."
            showExportError    = true
            return
        }

        let ok = ShareSheetPresenter.present(data: item.data, filename: item.filename)
        if !ok {
            exportErrorMessage = "No se ha podido abrir el menú de compartir."
            showExportError    = true
        }
    }

    // MARK: - Category row

    private func categoryRow(for category: TriviaCategory) -> some View {
        let count = questionStore.count(forPackID: pack.id, categoryID: category.id)
        let countLabel: String = switch pack.packType {
        case .classicBased:
            "\(count) \(count == 1 ? "propia" : "propias")"
        case .fullyCustom:
            "\(count)"
        }
        return HStack(spacing: 14) {
            Circle()
                .fill(category.color)
                .frame(width: 12, height: 12)

            Text(category.displayName)
                .font(.body)
                .foregroundStyle(AppTheme.primaryText)
                .lineLimit(1)

            Spacer()

            Text(countLabel)
                .font(.body.monospacedDigit())
                .foregroundStyle(AppTheme.secondaryText)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
        }
        .padding(16)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.cardBorder, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            pack.packType == .classicBased
                ? "\(category.displayName), \(count) \(count == 1 ? "pregunta propia" : "preguntas propias")"
                : "\(category.displayName), \(count) \(count == 1 ? "pregunta" : "preguntas")"
        )
    }
}
