//
//  TriviaQuestion.swift
//  Trivial
//
//  Question model decoded from the bundled JSON files.
//

import Foundation

struct TriviaQuestion: Codable, Identifiable, Hashable {
    let id: String
    let question: String
    let answer: String
    /// Stable category identifier, matches `TriviaCategory.id`.
    let category: String
    let difficulty: String?
}
