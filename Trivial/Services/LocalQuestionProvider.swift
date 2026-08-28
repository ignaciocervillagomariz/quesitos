//
//  LocalQuestionProvider.swift
//  Trivial
//
//  Loads questions from the appropriate source(s) and returns non-repeating
//  questions filtered by difficulty.
//
//  Source routing:
//    isBuiltIn            → language-aware bundled JSON only
//    packType .classicBased → probabilistic: bundled classic + pack-specific custom
//    packType .fullyCustom  → pack-specific custom questions only
//
//  Language-aware loading:
//    For a given resourceName (e.g. "classic_questions"), the provider tries
//    "{resourceName}_{lang}.json" first (e.g. "classic_questions_en.json"),
//    then falls back to "{resourceName}.json". This lets two independent
//    question sets coexist without schema changes.
//
//  For classic-based packs the frequency setting controls the probability that
//  a custom question is preferred. A one-time random roll selects the preferred
//  source; if that source has no eligible questions the other is used as fallback
//  (except when frequency == .customOnly, which never falls back to bundled).
//

import Foundation

final class LocalQuestionProvider: QuestionProvider {

    private let historyStore: QuestionHistoryStore
    private let customStore:  CustomQuestionStore
    /// In-memory cache keyed by the resolved file name (includes language suffix).
    private var bundleCache: [String: [TriviaQuestion]] = [:]

    init(historyStore: QuestionHistoryStore, customStore: CustomQuestionStore) {
        self.historyStore = historyStore
        self.customStore  = customStore
    }

    // MARK: - Protocol

    func supportsDifficulty(for pack: TriviaPack) -> Bool {
        guard let all = try? allQuestions(for: pack) else { return false }
        return all.contains { $0.difficulty != nil }
    }

    func nextQuestion(
        for category: TriviaCategory,
        pack: TriviaPack,
        settings: GameSettings
    ) throws -> TriviaQuestion {
        if !pack.isBuiltIn && pack.packType == .classicBased {
            return try nextQuestionWithFrequency(for: category, pack: pack, settings: settings)
        }
        return try nextQuestionFromPool(for: category, pack: pack, settings: settings)
    }

    // MARK: - Simple pool selection (built-in and fully-custom packs)

    private func nextQuestionFromPool(
        for category: TriviaCategory,
        pack: TriviaPack,
        settings: GameSettings
    ) throws -> TriviaQuestion {
        let all = try allQuestions(for: pack).filter { $0.category == category.id }
        guard !all.isEmpty else { throw QuestionProviderError.categoryEmpty }

        let filtered = applyDifficultyFilter(to: all, settings: settings)
        guard !filtered.isEmpty else { throw QuestionProviderError.noQuestionsForDifficulty }

        let used      = historyStore.usedIDs(packID: pack.id, categoryID: category.id)
        let remaining = filtered.filter { !used.contains($0.id) }
        guard let picked = remaining.randomElement() else {
            throw QuestionProviderError.noQuestionsRemaining
        }

        historyStore.markUsed(id: picked.id, packID: pack.id, categoryID: category.id)
        return picked
    }

    // MARK: - Frequency-based selection (classic-based packs)

    private func nextQuestionWithFrequency(
        for category: TriviaCategory,
        pack: TriviaPack,
        settings: GameSettings
    ) throws -> TriviaQuestion {
        let used = historyStore.usedIDs(packID: pack.id, categoryID: category.id)

        let bundledInCat = (try bundledQuestions(resourceName: "classic_questions"))
            .filter { $0.category == category.id }
        let customInCat  = customStore.questions(forPackID: pack.id)
            .filter { $0.category == category.id }

        let bundledFiltered = applyDifficultyFilter(to: bundledInCat,  settings: settings)
        let customFiltered  = applyDifficultyFilter(to: customInCat,   settings: settings)

        let bundledEligible = bundledFiltered.filter { !used.contains($0.id) }
        let customEligible  = customFiltered.filter  { !used.contains($0.id) }

        let frequency = settings.customFrequency

        if frequency == .customOnly {
            guard !customEligible.isEmpty else {
                if customInCat.isEmpty    { throw QuestionProviderError.categoryEmpty }
                if customFiltered.isEmpty { throw QuestionProviderError.noQuestionsForDifficulty }
                throw QuestionProviderError.noQuestionsRemaining
            }
            let picked = customEligible.randomElement()!
            historyStore.markUsed(id: picked.id, packID: pack.id, categoryID: category.id)
            return picked
        }

        let preferCustom = Double.random(in: 0..<1) < frequency.probability
        let primary  = preferCustom ? customEligible  : bundledEligible
        let fallback = preferCustom ? bundledEligible : customEligible

        guard let picked = primary.randomElement() ?? fallback.randomElement() else {
            let allInCat    = bundledInCat + customInCat
            if allInCat.isEmpty { throw QuestionProviderError.categoryEmpty }
            let allFiltered = applyDifficultyFilter(to: allInCat, settings: settings)
            if allFiltered.isEmpty { throw QuestionProviderError.noQuestionsForDifficulty }
            throw QuestionProviderError.noQuestionsRemaining
        }

        historyStore.markUsed(id: picked.id, packID: pack.id, categoryID: category.id)
        return picked
    }

    // MARK: - Helpers

    private func allQuestions(for pack: TriviaPack) throws -> [TriviaQuestion] {
        if pack.isBuiltIn {
            return try bundledQuestions(resourceName: pack.resourceName!)
        }
        switch pack.packType {
        case .classicBased:
            let bundled = try bundledQuestions(resourceName: "classic_questions")
            let custom  = customStore.questions(forPackID: pack.id)
            return bundled + custom
        case .fullyCustom:
            return customStore.questions(forPackID: pack.id)
        }
    }

    /// Loads a bundled JSON question file, preferring the language-specific variant.
    /// Tries "{resourceName}_{lang}.json" first, falls back to "{resourceName}.json".
    /// Results are cached per resolved filename to avoid redundant disk reads.
    private func bundledQuestions(resourceName: String) throws -> [TriviaQuestion] {
        let lang         = LanguageManager.shared.activeLanguageCode
        let localizedKey = "\(resourceName)_\(lang)"

        if let cached = bundleCache[localizedKey] { return cached }

        let url: URL? = Bundle.main.url(forResource: localizedKey, withExtension: "json")
                     ?? Bundle.main.url(forResource: resourceName,  withExtension: "json")

        guard let url else { throw QuestionProviderError.resourceNotFound }

        let decoded = try JSONDecoder().decode([TriviaQuestion].self, from: Data(contentsOf: url))
        bundleCache[localizedKey] = decoded
        return decoded
    }

    private func applyDifficultyFilter(
        to questions: [TriviaQuestion],
        settings: GameSettings
    ) -> [TriviaQuestion] {
        guard settings.difficulty != .all else { return questions }
        return questions.filter {
            $0.difficulty == nil || $0.difficulty == settings.difficulty.rawValue
        }
    }
}
