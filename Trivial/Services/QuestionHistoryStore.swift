//
//  QuestionHistoryStore.swift
//  Trivial
//
//  Tracks used question IDs per pack+category, persisted in UserDefaults.
//
//  Key format: "usedQuestions.<packID>.<categoryID>"
//

import Foundation

final class QuestionHistoryStore {

    private let defaults: UserDefaults
    private let keyPrefix = "usedQuestions"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private func key(packID: String, categoryID: String) -> String {
        "\(keyPrefix).\(packID).\(categoryID)"
    }

    func usedIDs(packID: String, categoryID: String) -> Set<String> {
        Set(defaults.stringArray(forKey: key(packID: packID, categoryID: categoryID)) ?? [])
    }

    func markUsed(id: String, packID: String, categoryID: String) {
        var ids = usedIDs(packID: packID, categoryID: categoryID)
        ids.insert(id)
        defaults.set(Array(ids), forKey: key(packID: packID, categoryID: categoryID))
    }

    func reset(packID: String, categoryID: String) {
        defaults.removeObject(forKey: key(packID: packID, categoryID: categoryID))
    }

    func resetAll(packID: String, categories: [TriviaCategory]) {
        for category in categories {
            reset(packID: packID, categoryID: category.id)
        }
    }

    /// Removes a single question ID from the used set — call after a question is
    /// deleted or moved to a different category.
    func removeUsedID(id: String, packID: String, categoryID: String) {
        var ids = usedIDs(packID: packID, categoryID: categoryID)
        guard ids.contains(id) else { return }
        ids.remove(id)
        if ids.isEmpty {
            defaults.removeObject(forKey: key(packID: packID, categoryID: categoryID))
        } else {
            defaults.set(Array(ids), forKey: key(packID: packID, categoryID: categoryID))
        }
    }
}
