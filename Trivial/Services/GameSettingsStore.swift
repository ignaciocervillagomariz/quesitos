//
//  GameSettingsStore.swift
//  Trivial
//
//  Persists lightweight GameSettings per trivia pack using UserDefaults.
//  The stored payload is a tiny JSON blob (~40 bytes) per pack.
//

import Foundation

final class GameSettingsStore {

    private let defaults  = UserDefaults.standard
    private let keyPrefix = "gameSettings"
    private let encoder   = JSONEncoder()
    private let decoder   = JSONDecoder()

    private func key(for packID: String) -> String { "\(keyPrefix).\(packID)" }

    func settings(for packID: String) -> GameSettings {
        guard let data = defaults.data(forKey: key(for: packID)),
              let s    = try? decoder.decode(GameSettings.self, from: data)
        else { return .default }
        return s
    }

    func save(_ settings: GameSettings, for packID: String) {
        guard let data = try? encoder.encode(settings) else { return }
        defaults.set(data, forKey: key(for: packID))
    }
}
