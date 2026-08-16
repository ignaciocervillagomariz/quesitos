//
//  GameSettings.swift
//  Trivial
//
//  Lightweight value types for per-pack game configuration.
//

import Foundation

// MARK: - Difficulty

enum Difficulty: String, Codable, CaseIterable, Identifiable {
    case all    = "all"
    case easy   = "facil"
    case medium = "media"
    case hard   = "dificil"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all:    return "Todas"
        case .easy:   return "Fácil"
        case .medium: return "Media"
        case .hard:   return "Difícil"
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
        case .fifteen:   return "15 segundos"
        case .thirty:    return "30 segundos"
        case .fortyfive: return "45 segundos"
        case .sixty:     return "60 segundos"
        case .ninety:    return "90 segundos"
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
        case .occasional: return "Ocasionales"
        case .balanced:   return "Equilibradas"
        case .frequent:   return "Frecuentes"
        case .customOnly: return "Solo personalizadas"
        }
    }

    var description: String {
        switch self {
        case .occasional: return "Aproximadamente 1 de cada 4"
        case .balanced:   return "Aproximadamente la mitad"
        case .frequent:   return "Aproximadamente 3 de cada 4"
        case .customOnly: return "No usar preguntas clásicas"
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
