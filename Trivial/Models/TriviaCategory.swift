//
//  TriviaCategory.swift
//  Trivial
//
//  A trivia category: stable id, Spanish display name, SF Symbol and color.
//

import SwiftUI

struct TriviaCategory: Identifiable, Hashable {
    /// Stable identifier, matches the `category` field in the JSON files.
    let id: String
    let displayName: String
    let iconName: String
    let color: Color

    // Equatable / Hashable by identity only.
    static func == (lhs: TriviaCategory, rhs: TriviaCategory) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

extension TriviaCategory {

    /// Categories for "Trivial clásico".
    static let classicCategories: [TriviaCategory] = [
        .init(id: "geografia",      displayName: "Geografía",        iconName: "globe.europe.africa.fill", color: AppTheme.geografia),
        .init(id: "historia",       displayName: "Historia",          iconName: "building.columns.fill",    color: AppTheme.historia),
        .init(id: "ciencia",        displayName: "Ciencia",           iconName: "atom",                     color: AppTheme.ciencia),
        .init(id: "arte_literatura",displayName: "Arte y literatura", iconName: "paintpalette.fill",         color: AppTheme.arteLiteratura),
        .init(id: "entretenimiento",displayName: "Entretenimiento",   iconName: "film.fill",                color: AppTheme.entretenimiento),
        .init(id: "deportes",       displayName: "Deportes",          iconName: "sportscourt.fill",         color: AppTheme.deportes)
    ]
}
