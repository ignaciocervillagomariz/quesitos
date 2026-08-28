//
//  CustomPackDetailView.swift
//  Trivial
//
//  Management screen for user-created trivia packs.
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
                        Label("Add question", systemImage: "plus")
                    }
                    Divider()
                    Button { buildAndShare() } label: {
                        Label("Share trivia", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share trivia")
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Options")
            }
        }
        .alert("Export error", isPresented: $showExportError) {
            Button("Accept", role: .cancel) { exportErrorMessage = nil }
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
                    Text(customCount == 1 ? "own question" : "own questions")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                    Text("Includes Classic Trivia questions")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText.opacity(0.7))
                        .padding(.top, 2)
                case .fullyCustom:
                    Text("\(customCount)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.primaryText)
                        .monospacedDigit()
                    Text(customCount == 1 ? "question in total" : "questions in total")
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
                Text("Play")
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
                Text("Add some questions to start playing")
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
            Text("QUESTIONS")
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
        let lm = LanguageManager.shared
        let questions = questionStore.questions(forPackID: pack.id)
        let frequency: CustomQuestionFrequency? = pack.packType == .classicBased
            ? settingsStore.settings(for: pack.id).customFrequency
            : nil

        guard let item = exportService.makeQuesoFile(
            pack: pack,
            questions: questions,
            customFrequency: frequency
        ) else {
            exportErrorMessage = lm.localizedString("error.export.prepareFailed")
            showExportError    = true
            return
        }

        let ok = ShareSheetPresenter.present(data: item.data, filename: item.filename)
        if !ok {
            exportErrorMessage = lm.localizedString("error.export.shareSheetFailed")
            showExportError    = true
        }
    }

    // MARK: - Category row

    private func categoryRow(for category: TriviaCategory) -> some View {
        let count = questionStore.count(forPackID: pack.id, categoryID: category.id)
        let countLabel: String = switch pack.packType {
        case .classicBased:
            "\(count) \(count == 1 ? LanguageManager.shared.localizedString("own") : LanguageManager.shared.localizedString("own_plural"))"
        case .fullyCustom:
            "\(count)"
        }
        return HStack(spacing: 14) {
            Circle()
                .fill(category.color)
                .frame(width: 12, height: 12)

            Text(category.localizedName)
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
                ? "\(category.displayName), \(count) \(count == 1 ? LanguageManager.shared.localizedString("own question") : LanguageManager.shared.localizedString("own questions"))"
                : "\(category.displayName), \(count) \(count == 1 ? LanguageManager.shared.localizedString("question") : LanguageManager.shared.localizedString("questions"))"
        )
    }
}
