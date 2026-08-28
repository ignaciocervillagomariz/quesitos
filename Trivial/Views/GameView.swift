//
//  GameView.swift
//  Trivial
//
//  Game screen for a given TriviaPack: wheel, question sheet, settings.
//

import SwiftUI

struct GameView: View {

    @State private var viewModel: GameViewModel
    private let questionStore: CustomQuestionStore

    init(pack: TriviaPack, historyStore: QuestionHistoryStore, questionStore: CustomQuestionStore) {
        _viewModel = State(initialValue: GameViewModel(
            pack: pack,
            provider: LocalQuestionProvider(historyStore: historyStore, customStore: questionStore),
            historyStore: historyStore
        ))
        self.questionStore = questionStore
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        ZStack {
            AppTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 16) {
                CategoryWheelView(categories: viewModel.categories) { category in
                    viewModel.selectCategory(category)
                }
                .padding(.horizontal, 16)
                .frame(maxWidth: 600, maxHeight: .infinity)

                Text("Drag to choose or spin the wheel randomly")
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
            }
            .padding(.vertical, 8)
        }
        .navigationTitle(viewModel.pack.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        viewModel.showSettingsSheet = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    Divider()
                    Button(role: .destructive) {
                        viewModel.resetAllQuestions()
                    } label: {
                        Label("Reset used questions", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Options")
            }
        }
        .onChange(of: viewModel.settings) { _, _ in
            viewModel.saveSettings()
        }
        .sheet(isPresented: $viewModel.showSettingsSheet) {
            GameSettingsView(
                settings: $viewModel.settings,
                supportsDifficulty: viewModel.supportsDifficulty,
                isClassicBased: !viewModel.pack.isBuiltIn && viewModel.pack.packType == .classicBased,
                hasCustomQuestions: questionStore.totalCount(forPackID: viewModel.pack.id) > 0
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $viewModel.showQuestionSheet) {
            if let category = viewModel.currentCategory,
               let question = viewModel.currentQuestion {
                QuestionSheetView(
                    category: category,
                    question: question,
                    timerDuration: viewModel.settings.timer.rawValue
                ) {
                    viewModel.closeQuestion()
                }
                .presentationDetents([.large])
            }
        }
        .alert("No questions left", isPresented: $viewModel.showEmptyCategoryAlert) {
            Button("Reset category") { viewModel.resetEmptyCategory() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("You've used all questions in this category with the selected difficulty.")
        }
        .alert("No questions", isPresented: $viewModel.showNoCategoryQuestionsAlert) {
            Button("Accept", role: .cancel) { }
        } message: {
            Text("This category has no questions yet.")
        }
        .alert("No questions with this difficulty", isPresented: $viewModel.showDifficultyEmptyAlert) {
            Button("Accept", role: .cancel) { }
        } message: {
            Text("There are no questions with this difficulty in the selected category. Try another difficulty.")
        }
    }
}
