//
//  TriviaCategory.swift
//  Trivial
//
//  A trivia category: stable id, localised display name, SF Symbol and color.
//

import SwiftUI

struct TriviaCategory: Identifiable, Hashable {
    /// Stable identifier – matches the `category` field in JSON files and
    /// the transport IDs used in .queso export. Never localised.
    let id: String
    /// Raw English display name. For classic categories this doubles as the
    /// fallback when a translation is unavailable; for custom (user-created)
    /// categories it is the user-supplied string and is never translated.
    private let _name: String
    /// String Catalog key used to look up the localised name.
    /// Non-nil for built-in classic categories; nil for custom categories.
    let localizationKey: String?
    let iconName: String
    let color: Color

    init(
        id: String,
        displayName: String,
        localizationKey: String? = nil,
        iconName: String,
        color: Color
    ) {
        self.id              = id
        self._name           = displayName
        self.localizationKey = localizationKey
        self.iconName        = iconName
        self.color           = color
    }

    /// Resolved display name for the active language.
    /// Used in non-SwiftUI string contexts (accessibility labels, etc.).
    var displayName: String {
        guard let key = localizationKey else { return _name }
        return LanguageManager.shared.localizedString(key)
    }

    /// A `LocalizedStringKey` for direct use in SwiftUI `Text` views.
    /// Resolves against the environment locale, enabling instant language
    /// switching when the locale is injected at the root.
    var localizedName: LocalizedStringKey {
        LocalizedStringKey(localizationKey ?? _name)
    }

    // Equatable / Hashable by identity only.
    static func == (lhs: TriviaCategory, rhs: TriviaCategory) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension TriviaCategory {

    /// The six built-in classic categories with stable IDs and String Catalog keys.
    /// IDs are shared with the .queso export format – never change them.
    static let classicCategories: [TriviaCategory] = [
        .init(id: "geografia",       displayName: "Geography",        localizationKey: "category.geography",
              iconName: "globe.europe.africa.fill",  color: AppTheme.geografia),
        .init(id: "historia",        displayName: "History",          localizationKey: "category.history",
              iconName: "building.columns.fill",     color: AppTheme.historia),
        .init(id: "ciencia",         displayName: "Science",          localizationKey: "category.science",
              iconName: "atom",                      color: AppTheme.ciencia),
        .init(id: "arte_literatura", displayName: "Arts & Literature",localizationKey: "category.arts_literature",
              iconName: "paintpalette.fill",          color: AppTheme.arteLiteratura),
        .init(id: "entretenimiento", displayName: "Entertainment",    localizationKey: "category.entertainment",
              iconName: "film.fill",                 color: AppTheme.entretenimiento),
        .init(id: "deportes",        displayName: "Sports",           localizationKey: "category.sports",
              iconName: "sportscourt.fill",          color: AppTheme.deportes)
    ]
}
