//
//  QuestionEditorView.swift
//  Trivial
//
//  Reusable sheet for creating or editing a question in a custom trivia pack.
//  FocusState drives the keyboard flow: question → answer → done.
//

import SwiftUI

struct QuestionEditorView: View {

    let categories: [TriviaCategory]
    let existingQuestion: TriviaQuestion?
    let onSave: (TriviaQuestion) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var questionText: String
    @State private var answerText: String
    @State private var selectedCategoryID: String
    @State private var selectedDifficulty: String? // nil = sin dificultad

    private enum Field: Hashable { case question, answer }
    @FocusState private var focusedField: Field?

    init(
        categories: [TriviaCategory],
        initialCategory: TriviaCategory?,
        existingQuestion: TriviaQuestion?,
        onSave: @escaping (TriviaQuestion) -> Void
    ) {
        self.categories       = categories
        self.existingQuestion = existingQuestion
        self.onSave           = onSave

        if let q = existingQuestion {
            _questionText        = State(initialValue: q.question)
            _answerText          = State(initialValue: q.answer)
            _selectedCategoryID  = State(initialValue: q.category)
            _selectedDifficulty  = State(initialValue: q.difficulty)
        } else {
            _questionText        = State(initialValue: "")
            _answerText          = State(initialValue: "")
            _selectedCategoryID  = State(initialValue: initialCategory?.id ?? categories.first?.id ?? "")
            _selectedDifficulty  = State(initialValue: nil)
        }
    }

    private var isValid: Bool {
        !questionText.trimmingCharacters(in: .whitespaces).isEmpty &&
        !answerText.trimmingCharacters(in: .whitespaces).isEmpty &&
        !selectedCategoryID.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Pregunta") {
                    TextField("Escribe la pregunta…", text: $questionText, axis: .vertical)
                        .lineLimit(3...8)
                        .focused($focusedField, equals: .question)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .answer }
                }

                Section("Respuesta") {
                    TextField("Escribe la respuesta…", text: $answerText, axis: .vertical)
                        .lineLimit(2...6)
                        .focused($focusedField, equals: .answer)
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                }

                Section("Categoría") {
                    Picker("Categoría", selection: $selectedCategoryID) {
                        ForEach(categories) { cat in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(cat.color)
                                    .frame(width: 10, height: 10)
                                Text(cat.displayName)
                            }
                            .tag(cat.id)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Dificultad") {
                    Picker("Dificultad", selection: $selectedDifficulty) {
                        Text("Sin dificultad").tag(nil as String?)
                        Text("Fácil").tag("facil" as String?)
                        Text("Media").tag("media" as String?)
                        Text("Difícil").tag("dificil" as String?)
                    }
                    .pickerStyle(.menu)
                }
            }
            .navigationTitle(existingQuestion == nil ? "Nueva pregunta" : "Editar pregunta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        saveAndDismiss()
                    }
                    .disabled(!isValid)
                }
            }
        }
    }

    private func saveAndDismiss() {
        let trimmedQuestion = questionText.trimmingCharacters(in: .whitespaces)
        let trimmedAnswer   = answerText.trimmingCharacters(in: .whitespaces)
        guard !trimmedQuestion.isEmpty, !trimmedAnswer.isEmpty else { return }

        let question = TriviaQuestion(
            id:         existingQuestion?.id ?? UUID().uuidString,
            question:   trimmedQuestion,
            answer:     trimmedAnswer,
            category:   selectedCategoryID,
            difficulty: selectedDifficulty
        )
        onSave(question)
        dismiss()
    }
}
