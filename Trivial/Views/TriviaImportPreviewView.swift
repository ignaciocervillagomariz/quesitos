//
//  TriviaImportPreviewView.swift
//  Trivial
//
//  Shows a decoded .queso file preview before the user confirms import.
//

import SwiftUI

struct TriviaImportPreviewView: View {

    let preview: TriviaImportPreview
    let isDuplicate: Bool
    let resolvedName: String
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(preview.packName)
                            .font(.title2.bold())
                        Text(packTypeLabel)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Content") {
                    HStack {
                        Label(questionSummaryLabel, systemImage: "questionmark.circle")
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }

                    if let freq = preview.customFrequency {
                        HStack {
                            Label("Custom frequency", systemImage: "slider.horizontal.3")
                            Spacer()
                            Text(freq.displayName)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Categories") {
                    ForEach(Array(preview.categories.enumerated()), id: \.offset) { _, cat in
                        HStack {
                            Text(cat.name)
                            Spacer()
                            Text("\(cat.count)")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                }

                if isDuplicate {
                    Section {
                        Label {
                            Text("Already exists a trivia named \"\(preview.packName)\". It will be imported as \"\(resolvedName)\".")
                                .font(.footnote)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
            .navigationTitle("Import trivia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel", role: .cancel, action: onCancel)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Import") { onConfirm() }
                        .bold()
                        .accessibilityLabel("Confirm import")
                }
            }
        }
        .accessibilityLabel("Import trivia preview")
    }

    // MARK: - Helpers

    private var packTypeLabel: String {
        switch preview.packType {
        case .fullyCustom:  return LanguageManager.shared.localizedString("Custom from scratch")
        case .classicBased: return LanguageManager.shared.localizedString("Based on the classic")
        }
    }

    private var questionSummaryLabel: String {
        let n = preview.totalQuestions
        let lm = LanguageManager.shared
        switch preview.packType {
        case .fullyCustom:
            return "\(n) \(n == 1 ? lm.localizedString("question") : lm.localizedString("questions"))"
        case .classicBased:
            return "\(n) \(n == 1 ? lm.localizedString("own question") : lm.localizedString("own questions"))"
        }
    }
}
