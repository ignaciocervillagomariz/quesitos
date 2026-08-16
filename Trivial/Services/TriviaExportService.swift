//
//  TriviaExportService.swift
//  Trivial
//
//  Builds, encodes, and writes .queso export packages.
//

import Foundation

struct TriviaExportService {

    // MARK: - Build package

    func buildPackage(
        pack: TriviaPack,
        questions: [TriviaQuestion],
        customFrequency: CustomQuestionFrequency?
    ) -> TriviaExportPackage {
        // Map internal category IDs to transport IDs.
        // classicBased: use stable classic IDs (e.g. "geografia") so the receiving
        //   device maps them back without guessing from position.
        // fullyCustom: positional IDs ("category_0" … "category_5").
        let transportIDMap: [String: String]
        let exportCategories: [TriviaExportCategory]

        switch pack.packType {
        case .classicBased:
            transportIDMap   = Dictionary(uniqueKeysWithValues: pack.categories.map { ($0.id, $0.id) })
            exportCategories = pack.categories.map { TriviaExportCategory(id: $0.id, name: $0.displayName) }

        case .fullyCustom:
            let indexed      = pack.categories.enumerated().map { idx, cat in (cat.id, "category_\(idx)") }
            transportIDMap   = Dictionary(uniqueKeysWithValues: indexed)
            exportCategories = pack.categories.enumerated().map { idx, cat in
                TriviaExportCategory(id: "category_\(idx)", name: cat.displayName)
            }
        }

        let exportQuestions: [TriviaExportQuestion] = questions.enumerated().map { idx, q in
            TriviaExportQuestion(
                id:         "question_\(idx)",
                question:   q.question,
                answer:     q.answer,
                categoryID: transportIDMap[q.category] ?? q.category,
                difficulty: q.difficulty
            )
        }

        let trivia = TriviaExportTrivia(
            name:                    pack.name,
            type:                    pack.packType.rawValue,
            categories:              exportCategories,
            customQuestionFrequency: customFrequency?.rawValue,
            questions:               exportQuestions
        )

        return TriviaExportPackage(
            schemaVersion: TriviaExportPackage.currentSchemaVersion,
            exportedAt:    Date(),
            app:           "Quesitos",
            trivia:        trivia
        )
    }

    // MARK: - Encode

    func encode(_ package: TriviaExportPackage) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting     = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(package)
    }

    // MARK: - QuesoFile for sharing

    func makeQuesoFile(pack: TriviaPack, questions: [TriviaQuestion], customFrequency: CustomQuestionFrequency?) -> QuesoFile? {
        let package  = buildPackage(pack: pack, questions: questions, customFrequency: customFrequency)
        guard let data = try? encode(package) else { return nil }
        let name = filename(for: pack.name)
        return QuesoFile(data: data, filename: name)
    }

    // MARK: - Filename

    func filename(for packName: String) -> String {
        let trimmed   = packName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return "Quesitos.queso" }
        let sanitized = sanitize(trimmed)
        return sanitized.isEmpty ? "Quesitos.queso" : "\(sanitized).queso"
    }

    // MARK: - Private

    private func sanitize(_ name: String) -> String {
        let forbidden = CharacterSet(charactersIn: "/\\:*?\"<>|\0")
        return name.unicodeScalars
            .filter { !forbidden.contains($0) }
            .reduce("") { $0 + String($1) }
            .trimmingCharacters(in: .whitespaces)
    }
}
