//
//  GameView.swift
//  Trivial
//
//  Game screen for a given TriviaPack: wheel, question sheet, settings.
//

import SwiftUI

struct GameView: View {

    @State private var viewModel: GameViewModel
    /// Retained to pass custom-question availability info to the settings sheet.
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

                Text("Arrastra para elegir o lanza la rueda al azar")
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
        // Force dark appearance on the navigation bar so title and back button
        // remain white against the dark gradient that extends behind the bar.
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        viewModel.showSettingsSheet = true
                    } label: {
                        Label("Ajustes", systemImage: "gearshape")
                    }
                    Divider()
                    Button(role: .destructive) {
                        viewModel.resetAllQuestions()
                    } label: {
                        Label("Reiniciar preguntas usadas", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Opciones")
            }
        }
        // Save settings whenever they change.
        .onChange(of: viewModel.settings) { _, _ in
            viewModel.saveSettings()
        }
        // Settings sheet.
        .sheet(isPresented: $viewModel.showSettingsSheet) {
            GameSettingsView(
                settings: $viewModel.settings,
                supportsDifficulty: viewModel.supportsDifficulty,
                isClassicBased: !viewModel.pack.isBuiltIn && viewModel.pack.packType == .classicBased,
                hasCustomQuestions: questionStore.totalCount(forPackID: viewModel.pack.id) > 0
            )
            .presentationDetents([.medium, .large])
        }
        // Question sheet – passes the configured timer duration.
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
        .alert("No quedan preguntas", isPresented: $viewModel.showEmptyCategoryAlert) {
            Button("Reiniciar categoría") { viewModel.resetEmptyCategory() }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("Has usado todas las preguntas de esta categoría con la dificultad seleccionada.")
        }
        .alert("Sin preguntas", isPresented: $viewModel.showNoCategoryQuestionsAlert) {
            Button("Aceptar", role: .cancel) { }
        } message: {
            Text("Esta categoría no tiene preguntas todavía.")
        }
        .alert("Sin preguntas de esta dificultad", isPresented: $viewModel.showDifficultyEmptyAlert) {
            Button("Aceptar", role: .cancel) { }
        } message: {
            Text("No hay preguntas de esta dificultad en la categoría seleccionada. Prueba con otra dificultad.")
        }
    }
}
