//
//  TriviaImportService.swift
//  Trivial
//
//  Validates and persists imported .queso files.
//  Both the in-app file picker and the external onOpenURL flow share this pipeline.
//

import Foundation

// MARK: - Import preview

struct TriviaImportPreview {
    let packName: String
    let packType: TriviaPackType
    /// Category name + per-category question count.
    let categories: [(name: String, count: Int)]
    let totalQuestions: Int
    /// nil for fullyCustom packs.
    let customFrequency: CustomQuestionFrequency?
}

// MARK: - Import errors

enum TriviaImportError: LocalizedError {
    case readFailed
    case decodeFailed
    case unsupportedVersion
    case invalid(String)

    var errorDescription: String? {
        let lm = LanguageManager.shared
        switch self {
        case .readFailed:         return lm.localizedString("error.import.readFailed")
        case .decodeFailed:       return lm.localizedString("error.import.decodeFailed")
        case .unsupportedVersion: return lm.localizedString("error.import.unsupportedVersion")
        case .invalid(let msg):   return msg
        }
    }
}

// MARK: - Service

struct TriviaImportService {

    private let maxQuestions  = 5000
    private let maxTextLength = 2000

    // MARK: - Validate (does NOT persist anything)

    func validate(url: URL) throws -> (TriviaExportPackage, TriviaImportPreview) {
        let accessGranted = url.startAccessingSecurityScopedResource()
        defer { if accessGranted { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url) else {
            throw TriviaImportError.readFailed
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard let package = try? decoder.decode(TriviaExportPackage.self, from: data) else {
            throw TriviaImportError.decodeFailed
        }

        guard package.schemaVersion <= TriviaExportPackage.currentSchemaVersion else {
            throw TriviaImportError.unsupportedVersion
        }

        let preview = try validateTrivia(package.trivia)
        return (package, preview)
    }

    // MARK: - Duplicate-name resolution

    func resolvedName(for candidate: String, in store: TriviaStore) -> (name: String, isDuplicate: Bool) {
        guard store.customPacks.contains(where: { $0.name == candidate }) else {
            return (candidate, false)
        }
        var n = 2
        while store.customPacks.contains(where: { $0.name == "\(candidate) (\(n))" }) { n += 1 }
        return ("\(candidate) (\(n))", true)
    }

    // MARK: - Persist (call only after validate succeeds and user confirms)

    func persist(
        package: TriviaExportPackage,
        resolvedName: String,
        store: TriviaStore,
        questionStore: CustomQuestionStore,
        settingsStore: GameSettingsStore
    ) throws {
        let trivia = package.trivia
        let lm = LanguageManager.shared
        guard let packType = TriviaPackType(rawValue: trivia.type) else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.invalidType"))
        }

        let newPackID = UUID().uuidString
        var catIDMap:      [String: String] = [:]
        var categoryNames: [String]         = []

        switch packType {
        case .fullyCustom:
            for (idx, cat) in trivia.categories.enumerated() {
                let localID = "\(newPackID)_cat_\(idx)"
                catIDMap[cat.id] = localID
                categoryNames.append(cat.name.trimmingCharacters(in: .whitespaces))
            }
        case .classicBased:
            for cat in trivia.categories { catIDMap[cat.id] = cat.id }
        }

        let importedQuestions: [TriviaQuestion] = trivia.questions.map { q in
            TriviaQuestion(
                id:         UUID().uuidString,
                question:   q.question,
                answer:     q.answer,
                category:   catIDMap[q.categoryID] ?? q.categoryID,
                difficulty: q.difficulty
            )
        }

        store.importPack(
            id:            newPackID,
            name:          resolvedName,
            categoryNames: categoryNames,
            packType:      packType
        )

        for q in importedQuestions {
            questionStore.add(q, packID: newPackID)
        }

        if packType == .classicBased,
           let freqStr = trivia.customQuestionFrequency,
           let freq    = CustomQuestionFrequency(rawValue: freqStr) {
            var settings = settingsStore.settings(for: newPackID)
            settings.customFrequency = freq
            settingsStore.save(settings, for: newPackID)
        }
    }

    // MARK: - Private validation

    private func validateTrivia(_ trivia: TriviaExportTrivia) throws -> TriviaImportPreview {
        let lm = LanguageManager.shared
        let name = trivia.name.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.emptyName"))
        }
        guard name.count <= maxTextLength else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.nameTooLong"))
        }
        guard let packType = TriviaPackType(rawValue: trivia.type) else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.invalidType"))
        }
        guard trivia.categories.count == 6 else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.categoryCount"))
        }

        let catIDs = trivia.categories.map { $0.id }
        guard Set(catIDs).count == catIDs.count else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.duplicateCategoryIDs"))
        }

        if packType == .fullyCustom {
            for cat in trivia.categories {
                guard !cat.name.trimmingCharacters(in: .whitespaces).isEmpty else {
                    throw TriviaImportError.invalid(lm.localizedString("error.import.emptyCategoryName"))
                }
            }
        }

        guard trivia.questions.count <= maxQuestions else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.tooManyQuestions"))
        }

        let qIDs = trivia.questions.map { $0.id }
        guard Set(qIDs).count == qIDs.count else {
            throw TriviaImportError.invalid(lm.localizedString("error.import.duplicateQuestionIDs"))
        }

        for q in trivia.questions {
            guard !q.question.trimmingCharacters(in: .whitespaces).isEmpty else {
                throw TriviaImportError.invalid(lm.localizedString("error.import.emptyQuestion"))
            }
            guard !q.answer.trimmingCharacters(in: .whitespaces).isEmpty else {
                throw TriviaImportError.invalid(lm.localizedString("error.import.emptyAnswer"))
            }
            guard q.question.count <= maxTextLength, q.answer.count <= maxTextLength else {
                throw TriviaImportError.invalid(lm.localizedString("error.import.textTooLong"))
            }
            guard catIDs.contains(q.categoryID) else {
                throw TriviaImportError.invalid(lm.localizedString("error.import.unknownCategory"))
            }
            if let diff = q.difficulty {
                guard Difficulty(rawValue: diff) != nil else {
                    throw TriviaImportError.invalid(lm.localizedString("error.import.invalidDifficulty"))
                }
            }
        }

        if packType == .classicBased, let freqStr = trivia.customQuestionFrequency {
            guard CustomQuestionFrequency(rawValue: freqStr) != nil else {
                throw TriviaImportError.invalid(lm.localizedString("error.import.invalidFrequency"))
            }
        }

        let byCategory = Dictionary(grouping: trivia.questions, by: { $0.categoryID })
        let categories = trivia.categories.map { cat in
            (name: cat.name, count: byCategory[cat.id]?.count ?? 0)
        }

        let freq: CustomQuestionFrequency? = {
            guard packType == .classicBased, let str = trivia.customQuestionFrequency else { return nil }
            return CustomQuestionFrequency(rawValue: str) ?? .balanced
        }()

        return TriviaImportPreview(
            packName:        name,
            packType:        packType,
            categories:      categories,
            totalQuestions:  trivia.questions.count,
            customFrequency: freq
        )
    }
}
