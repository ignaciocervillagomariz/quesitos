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
                // Pack identity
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

                // Question summary
                Section("Contenido") {
                    HStack {
                        Label(questionSummaryLabel, systemImage: "questionmark.circle")
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }

                    if let freq = preview.customFrequency {
                        HStack {
                            Label("Frecuencia personalizada", systemImage: "slider.horizontal.3")
                            Spacer()
                            Text(freq.displayName)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // Per-category breakdown
                Section("Categorías") {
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

                // Duplicate-name warning
                if isDuplicate {
                    Section {
                        Label {
                            Text("Ya existe un trivial llamado \"\(preview.packName)\". Se importará como \"\(resolvedName)\".")
                                .font(.footnote)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
            .navigationTitle("Importar trivial")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar", role: .cancel, action: onCancel)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Importar") { onConfirm() }
                        .bold()
                        .accessibilityLabel("Confirmar importación")
                }
            }
        }
        .accessibilityLabel("Vista previa de importación")
    }

    // MARK: - Helpers

    private var packTypeLabel: String {
        switch preview.packType {
        case .fullyCustom:  return "Personalizado desde cero"
        case .classicBased: return "Basado en el clásico"
        }
    }

    private var questionSummaryLabel: String {
        let n = preview.totalQuestions
        switch preview.packType {
        case .fullyCustom:
            return "\(n) \(n == 1 ? "pregunta" : "preguntas")"
        case .classicBased:
            return "\(n) \(n == 1 ? "pregunta propia" : "preguntas propias")"
        }
    }
}
