//
//  CustomQuestionStore.swift
//  Trivial
//
//  Persists user-authored questions for custom trivia packs.
//  One JSON file per pack in Application Support:
//      trivial_questions_<packID>.json
//
//  Reuses TriviaQuestion so the same QuestionProvider abstraction works
//  for both bundled (JSON) and custom (stored) packs.
//

import Foundation

@Observable
final class CustomQuestionStore {

    // In-memory cache; keyed by pack ID.
    private var cache: [String: [TriviaQuestion]] = [:]

    // MARK: - Read

    func questions(forPackID packID: String) -> [TriviaQuestion] {
        if let hit = cache[packID] { return hit }
        let loaded = loadFromDisk(packID: packID)
        cache[packID] = loaded
        return loaded
    }

    func questions(forPackID packID: String, categoryID: String) -> [TriviaQuestion] {
        questions(forPackID: packID).filter { $0.category == categoryID }
    }

    func totalCount(forPackID packID: String) -> Int {
        questions(forPackID: packID).count
    }

    func count(forPackID packID: String, categoryID: String) -> Int {
        questions(forPackID: packID, categoryID: categoryID).count
    }

    // MARK: - Write

    func add(_ question: TriviaQuestion, packID: String) {
        var qs = questions(forPackID: packID)
        qs.append(question)
        commit(qs, packID: packID)
    }

    func update(_ question: TriviaQuestion, packID: String) {
        var qs = questions(forPackID: packID)
        guard let idx = qs.firstIndex(where: { $0.id == question.id }) else { return }
        qs[idx] = question
        commit(qs, packID: packID)
    }

    /// Removes the question and returns its old category ID so the caller
    /// can prune the question-history entry.
    @discardableResult
    func delete(questionID: String, packID: String) -> String? {
        var qs = questions(forPackID: packID)
        guard let idx = qs.firstIndex(where: { $0.id == questionID }) else { return nil }
        let oldCategoryID = qs[idx].category
        qs.remove(at: idx)
        commit(qs, packID: packID)
        return oldCategoryID
    }

    /// Removes all questions for a pack — call when the pack itself is deleted.
    func deleteAll(forPackID packID: String) {
        cache[packID] = nil
        try? FileManager.default.removeItem(at: storeURL(packID: packID))
    }

    // MARK: - Persistence

    private func storeURL(packID: String) -> URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("trivial_questions_\(packID).json")
    }

    private func loadFromDisk(packID: String) -> [TriviaQuestion] {
        let url = storeURL(packID: packID)
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([TriviaQuestion].self, from: data)
        else { return [] }
        return decoded
    }

    private func commit(_ questions: [TriviaQuestion], packID: String) {
        cache[packID] = questions
        let url = storeURL(packID: packID)
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try JSONEncoder().encode(questions).write(to: url, options: .atomic)
        } catch {
            print("CustomQuestionStore save error: \(error)")
        }
    }
}
