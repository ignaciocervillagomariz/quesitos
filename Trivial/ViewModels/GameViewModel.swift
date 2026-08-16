//
//  GameViewModel.swift
//  Trivial
//
//  Drives a single game session. Owns per-pack settings and exposes
//  all alert / sheet state consumed by GameView.
//

import SwiftUI

@MainActor
@Observable
final class GameViewModel {

    let pack: TriviaPack
    let categories: [TriviaCategory]

    private let provider:      QuestionProvider
    private let historyStore:  QuestionHistoryStore
    private let settingsStore: GameSettingsStore

    // Per-pack settings (difficulty + timer).
    var settings: GameSettings

    // True when the pack has difficulty metadata worth filtering on.
    let supportsDifficulty: Bool

    // Question sheet.
    var currentCategory:   TriviaCategory?
    var currentQuestion:   TriviaQuestion?
    var showQuestionSheet  = false

    // Settings sheet.
    var showSettingsSheet  = false

    // Alert: all difficulty-filtered questions used up.
    var showEmptyCategoryAlert = false
    private var emptyCategory: TriviaCategory?

    // Alert: category has no questions at all (empty custom pack).
    var showNoCategoryQuestionsAlert = false

    // Alert: no questions exist for the chosen difficulty.
    var showDifficultyEmptyAlert = false

    init(pack: TriviaPack, provider: QuestionProvider, historyStore: QuestionHistoryStore) {
        let store           = GameSettingsStore()
        self.pack           = pack
        self.categories     = pack.categories
        self.provider       = provider
        self.historyStore   = historyStore
        self.settingsStore  = store
        self.settings       = store.settings(for: pack.id)
        self.supportsDifficulty = provider.supportsDifficulty(for: pack)
    }

    // MARK: - Actions

    func selectCategory(_ category: TriviaCategory) {
        do {
            let question = try provider.nextQuestion(for: category, pack: pack, settings: settings)
            currentCategory   = category
            currentQuestion   = question
            showQuestionSheet = true
        } catch QuestionProviderError.noQuestionsRemaining {
            emptyCategory          = category
            showEmptyCategoryAlert = true
        } catch QuestionProviderError.noQuestionsForDifficulty {
            showDifficultyEmptyAlert = true
        } catch {
            // categoryEmpty or resourceNotFound (empty custom pack).
            showNoCategoryQuestionsAlert = true
        }
    }

    func resetEmptyCategory() {
        guard let category = emptyCategory else { return }
        historyStore.reset(packID: pack.id, categoryID: category.id)
        emptyCategory = nil
        selectCategory(category)
    }

    func resetAllQuestions() {
        historyStore.resetAll(packID: pack.id, categories: categories)
    }

    func closeQuestion() {
        showQuestionSheet = false
    }

    func saveSettings() {
        settingsStore.save(settings, for: pack.id)
    }
}
