//
//  TriviaPack.swift
//  Trivial
//
//  A trivia pack – either built-in (read-only) or user-created.
//

import SwiftUI

// MARK: - Pack type

enum TriviaPackType: String, Codable {
    /// Six fixed classic categories. Bundled + pack-specific custom questions are eligible.
    case classicBased
    /// Fully user-defined category names. Only pack-specific custom questions are used.
    case fullyCustom
}

// MARK: - Model

struct TriviaPack: Identifiable, Hashable {
    let id: String
    var name: String
    var subtitle: String
    var iconName: String
    var categories: [TriviaCategory]
    /// True for bundled, hardcoded packs that cannot be renamed or deleted.
    let isBuiltIn: Bool
    /// Name of the JSON file in the app bundle (nil for custom packs).
    /// LocalQuestionProvider appends a language suffix before loading.
    let resourceName: String?
    let createdAt: Date
    /// Determines question sourcing behaviour for user-created packs.
    /// Ignored for built-in packs (isBuiltIn == true).
    var packType: TriviaPackType

    static func == (lhs: TriviaPack, rhs: TriviaPack) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - Built-in packs

extension TriviaPack {

    /// The name and subtitle are String Catalog keys looked up at the call site
    /// via `Text(LocalizedStringKey(pack.name))`.
    static let classic = TriviaPack(
        id:           "classic",
        name:         "Classic Trivia",
        subtitle:     "The six classic trivia categories",
        iconName:     "globe.americas.fill",
        categories:   TriviaCategory.classicCategories,
        isBuiltIn:    true,
        resourceName: "classic_questions",
        createdAt:    .distantPast,
        packType:     .fullyCustom   // unused for built-in packs
    )
}

// MARK: - Custom-pack helpers

extension TriviaPack {

    /// Color palette cycled across the six slots of a fully-custom pack.
    static let customSlotColors: [Color] = [
        AppTheme.geografia, AppTheme.historia, AppTheme.ciencia,
        AppTheme.arteLiteratura, AppTheme.entretenimiento, AppTheme.deportes
    ]

    /// SF Symbol name for each numbered slot in a fully-custom pack.
    static let customSlotIcons: [String] = [
        "1.circle.fill", "2.circle.fill", "3.circle.fill",
        "4.circle.fill", "5.circle.fill", "6.circle.fill"
    ]

    /// Builds six `TriviaCategory` values from user-supplied names.
    /// Category IDs are stable across restarts: "\(packID)_cat_\(index)".
    static func makeCategories(packID: String, names: [String]) -> [TriviaCategory] {
        names.enumerated().map { idx, name in
            TriviaCategory(
                id:          "\(packID)_cat_\(idx)",
                displayName: name,
                iconName:    customSlotIcons[idx % customSlotIcons.count],
                color:       customSlotColors[idx % customSlotColors.count]
            )
        }
    }
}
