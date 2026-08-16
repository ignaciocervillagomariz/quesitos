//
//  QuestionProvider.swift
//  Trivial
//
//  Abstraction for obtaining the next non-repeating question.
//

import Foundation

enum QuestionProviderError: Error {
    /// Bundled JSON resource for the pack could not be found.
    case resourceNotFound
    /// The category has no questions in the source data (includes empty custom packs).
    case categoryEmpty
    /// Every question matching the current difficulty filter has been used.
    case noQuestionsRemaining
    /// No questions exist for the chosen difficulty (regardless of history).
    case noQuestionsForDifficulty
}

/// Distinguishes where a playable question was loaded from.
/// Prepared for a future weighted-source probability setting; not yet used
/// to alter selection logic.
enum QuestionSource: Equatable {
    case bundled
    case custom
}

protocol QuestionProvider {
    func nextQuestion(
        for category: TriviaCategory,
        pack: TriviaPack,
        settings: GameSettings
    ) throws -> TriviaQuestion

    /// Returns true when at least one question in the pack has a non-nil difficulty value.
    /// Used to decide whether to show the difficulty picker in the settings UI.
    func supportsDifficulty(for pack: TriviaPack) -> Bool
}
