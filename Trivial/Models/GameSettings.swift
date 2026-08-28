//
//  GameSettings.swift
//  Trivial
//
//  Lightweight value types for per-pack game configuration.
//  Display names are resolved through LanguageManager so they follow
//  the active language without requiring any view rebuilds of their own.
//

import Foundation

// MARK: - Difficulty
//
//  Raw values ("facil", "media", "dificil") are intentionally kept in Spanish
//  for storage and .queso compatibility. Only the displayed labels are localised.

enum Difficulty: String, Codable, CaseIterable, Identifiable {
    case all    = "all"
    case easy   = "facil"
    case medium = "media"
    case hard   = "dificil"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all:    return LanguageManager.shared.localizedString("All")
        case .easy:   return LanguageManager.shared.localizedString("Easy")
        case .medium: return LanguageManager.shared.localizedString("Medium")
        case .hard:   return LanguageManager.shared.localizedString("Hard")
        }
    }
}

// MARK: - Timer option

enum TimerOption: Int, Codable, CaseIterable, Identifiable {
    case fifteen   = 15
    case thirty    = 30
    case fortyfive = 45
    case sixty     = 60
    case ninety    = 90

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .fifteen:   return LanguageManager.shared.localizedString("15 seconds")
        case .thirty:    return LanguageManager.shared.localizedString("30 seconds")
        case .fortyfive: return LanguageManager.shared.localizedString("45 seconds")
        case .sixty:     return LanguageManager.shared.localizedString("60 seconds")
        case .ninety:    return LanguageManager.shared.localizedString("90 seconds")
        }
    }
}

// MARK: - Custom question frequency

/// Controls how often custom questions are preferred over bundled classic ones
/// in a classic-based trivia pack. Stored per pack alongside difficulty and timer.
enum CustomQuestionFrequency: String, Codable, CaseIterable, Identifiable {
    case occasional = "occasional"
    case balanced   = "balanced"
    case frequent   = "frequent"
    case customOnly = "customOnly"

    var id: String { rawValue }

    /// Probability (0–1) that a custom question is preferred when both sources are eligible.
    var probability: Double {
        switch self {
        case .occasional: return 0.25
        case .balanced:   return 0.50
        case .frequent:   return 0.75
        case .customOnly: return 1.00
        }
    }

    var displayName: String {
        switch self {
        case .occasional: return LanguageManager.shared.localizedString("Occasional")
        case .balanced:   return LanguageManager.shared.localizedString("Balanced")
        case .frequent:   return LanguageManager.shared.localizedString("Frequent")
        case .customOnly: return LanguageManager.shared.localizedString("Custom only")
        }
    }

    var description: String {
        switch self {
        case .occasional: return LanguageManager.shared.localizedString("About 1 in 4")
        case .balanced:   return LanguageManager.shared.localizedString("About half")
        case .frequent:   return LanguageManager.shared.localizedString("About 3 in 4")
        case .customOnly: return LanguageManager.shared.localizedString("Don't use classic questions")
        }
    }
}

// MARK: - Settings bundle

struct GameSettings: Codable, Equatable {
    var difficulty:      Difficulty              = .all
    var timer:           TimerOption             = .fortyfive
    var customFrequency: CustomQuestionFrequency = .balanced

    static let `default` = GameSettings()

    enum CodingKeys: CodingKey {
        case difficulty, timer, customFrequency
    }
}

// Custom decoder lives in an extension so Swift still synthesises the
// memberwise and no-argument initialisers for the struct.
// decodeIfPresent lets old persisted blobs (which lack customFrequency)
// decode safely, preserving stored difficulty and timer values.
extension GameSettings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        difficulty      = (try? c.decodeIfPresent(Difficulty.self,              forKey: .difficulty))      ?? .all
        timer           = (try? c.decodeIfPresent(TimerOption.self,             forKey: .timer))           ?? .fortyfive
        customFrequency = (try? c.decodeIfPresent(CustomQuestionFrequency.self, forKey: .customFrequency)) ?? .balanced
    }
}
