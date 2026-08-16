//
//  TriviaStore.swift
//  Trivial
//
//  Observable store for all trivia packs.
//  Built-in packs live in memory only; user-created packs are persisted
//  to Application Support as a JSON array of StoredPack values.
//
//  Migration: existing packs without a `packType` field are decoded as
//  `.fullyCustom`, preserving all their names, categories, and questions.
//

import Foundation

// MARK: - Persistence model

private struct StoredPack: Codable {
    let id: String
    var name: String
    /// Category names for fully-custom packs. Empty for classic-based packs
    /// (categories are always derived from TriviaCategory.classicCategories).
    var categoryNames: [String]
    let createdAt: Date
    var packType: TriviaPackType

    // Custom decode for safe migration: old records without packType default to .fullyCustom.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self,         forKey: .id)
        name          = try c.decode(String.self,         forKey: .name)
        categoryNames = try c.decode([String].self,       forKey: .categoryNames)
        createdAt     = try c.decode(Date.self,           forKey: .createdAt)
        packType      = try c.decodeIfPresent(TriviaPackType.self, forKey: .packType) ?? .fullyCustom
    }

    init(id: String, name: String, categoryNames: [String], createdAt: Date, packType: TriviaPackType) {
        self.id            = id
        self.name          = name
        self.categoryNames = categoryNames
        self.createdAt     = createdAt
        self.packType      = packType
    }
}

// MARK: - Store

@Observable
final class TriviaStore {

    // Built-in pack (always present, cannot be edited or deleted).
    let classicPack = TriviaPack.classic

    // User-created packs, loaded from disk on init.
    private(set) var customPacks: [TriviaPack] = []

    init() { loadCustomPacks() }

    // MARK: - Public mutations

    /// Creates a user-defined pack.
    /// For `.classicBased` packs `categoryNames` is ignored — the six classic
    /// categories are assigned automatically.
    func createPack(name: String, categoryNames: [String], packType: TriviaPackType) {
        let id = UUID().uuidString
        let categories: [TriviaCategory]
        let icon: String
        switch packType {
        case .classicBased:
            categories = TriviaCategory.classicCategories
            icon       = "crown.fill"
        case .fullyCustom:
            categories = TriviaPack.makeCategories(packID: id, names: categoryNames)
            icon       = "square.grid.2x2.fill"
        }
        let pack = TriviaPack(
            id:           id,
            name:         name,
            subtitle:     "",
            iconName:     icon,
            categories:   categories,
            isBuiltIn:    false,
            resourceName: nil,
            createdAt:    Date(),
            packType:     packType
        )
        customPacks.append(pack)
        saveCustomPacks()
    }

    func rename(packID: String, to newName: String) {
        guard let idx = customPacks.firstIndex(where: { $0.id == packID }) else { return }
        customPacks[idx].name = newName
        saveCustomPacks()
    }

    func delete(packID: String) {
        customPacks.removeAll { $0.id == packID }
        saveCustomPacks()
    }

    /// Imports a pack with a caller-supplied ID (preserves relationship IDs from export).
    func importPack(id: String, name: String, categoryNames: [String], packType: TriviaPackType) {
        let categories: [TriviaCategory]
        let icon: String
        switch packType {
        case .classicBased:
            categories = TriviaCategory.classicCategories
            icon       = "crown.fill"
        case .fullyCustom:
            categories = TriviaPack.makeCategories(packID: id, names: categoryNames)
            icon       = "square.grid.2x2.fill"
        }
        let pack = TriviaPack(
            id:           id,
            name:         name,
            subtitle:     "",
            iconName:     icon,
            categories:   categories,
            isBuiltIn:    false,
            resourceName: nil,
            createdAt:    Date(),
            packType:     packType
        )
        customPacks.append(pack)
        saveCustomPacks()
    }

    // MARK: - Persistence

    private var storeURL: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("trivial_custom_packs.json")
    }

    private func saveCustomPacks() {
        let stored = customPacks.map { pack in
            StoredPack(
                id:            pack.id,
                name:          pack.name,
                // Classic-based packs store no category names; fully-custom packs store them.
                categoryNames: pack.packType == .classicBased
                    ? []
                    : pack.categories.map { $0.displayName },
                createdAt:     pack.createdAt,
                packType:      pack.packType
            )
        }
        do {
            let dir = storeURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(stored)
            try data.write(to: storeURL, options: .atomic)
        } catch {
            print("TriviaStore save error: \(error)")
        }
    }

    private func loadCustomPacks() {
        guard FileManager.default.fileExists(atPath: storeURL.path),
              let data = try? Data(contentsOf: storeURL),
              let stored = try? JSONDecoder().decode([StoredPack].self, from: data)
        else { return }

        customPacks = stored.map { s in
            let categories: [TriviaCategory]
            let icon: String
            switch s.packType {
            case .classicBased:
                categories = TriviaCategory.classicCategories
                icon       = "crown.fill"
            case .fullyCustom:
                categories = TriviaPack.makeCategories(packID: s.id, names: s.categoryNames)
                icon       = "square.grid.2x2.fill"
            }
            return TriviaPack(
                id:           s.id,
                name:         s.name,
                subtitle:     "",
                iconName:     icon,
                categories:   categories,
                isBuiltIn:    false,
                resourceName: nil,
                createdAt:    s.createdAt,
                packType:     s.packType
            )
        }
    }
}
