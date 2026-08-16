//
//  TriviaExportPackage.swift
//  Trivial
//
//  Versioned Codable transport model for .queso file exports.
//  Intentionally separate from internal persistence models so future
//  schema changes do not automatically break existing files.
//

import Foundation
import UniformTypeIdentifiers

// MARK: - UTType

extension UTType {
    /// The exported UTType for .queso trivia files owned by Quesitos.
    static let quesoTrivia = UTType(exportedAs: "iCervi.Trivial.queso", conformingTo: .json)
}

// MARK: - File holder

/// Holds encoded .queso data and the intended filename for sharing.
struct QuesoFile {
    let data: Data
    let filename: String
}

// MARK: - Schema version

extension TriviaExportPackage {
    static let currentSchemaVersion = 1
}

// MARK: - Top-level package

struct TriviaExportPackage: Codable {
    let schemaVersion: Int
    let exportedAt: Date
    let app: String
    let trivia: TriviaExportTrivia
}

// MARK: - Trivia payload

struct TriviaExportTrivia: Codable {
    let name: String
    /// TriviaPackType rawValue: "fullyCustom" or "classicBased".
    let type: String
    let categories: [TriviaExportCategory]
    /// nil for fullyCustom packs; CustomQuestionFrequency rawValue for classicBased.
    let customQuestionFrequency: String?
    let questions: [TriviaExportQuestion]
}

// MARK: - Category DTO

struct TriviaExportCategory: Codable {
    /// Transport-only identifier. Not preserved as a local ID on import.
    /// For classicBased packs this equals the stable classic category ID so
    /// the receiving device maps it back without guessing.
    let id: String
    let name: String
}

// MARK: - Question DTO

struct TriviaExportQuestion: Codable {
    /// Transport-only identifier used only to verify uniqueness within the package.
    let id: String
    let question: String
    let answer: String
    /// References TriviaExportCategory.id within this package.
    let categoryID: String
    let difficulty: String?
}
