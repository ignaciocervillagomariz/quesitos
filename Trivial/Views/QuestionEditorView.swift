//
//  QuestionEditorView.swift
//  Trivial
//
//  Reusable sheet for creating or editing a question in a custom trivia pack.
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
    @State private var selectedDifficulty: String?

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
                Section("Question") {
                    TextField("Write the question…", text: $questionText, axis: .vertical)
                        .lineLimit(3...8)
                        .focused($focusedField, equals: .question)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .answer }
                }

                Section("Answer") {
                    TextField("Write the answer…", text: $answerText, axis: .vertical)
                        .lineLimit(2...6)
                        .focused($focusedField, equals: .answer)
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                }

                Section("Category") {
                    Picker("Category", selection: $selectedCategoryID) {
                        ForEach(categories) { cat in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(cat.color)
                                    .frame(width: 10, height: 10)
                                Text(cat.localizedName)
                            }
                            .tag(cat.id)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Difficulty") {
                    Picker("Difficulty", selection: $selectedDifficulty) {
                        Text("No difficulty").tag(nil as String?)
                        Text("Easy").tag("facil" as String?)
                        Text("Medium").tag("media" as String?)
                        Text("Hard").tag("dificil" as String?)
                    }
                    .pickerStyle(.menu)
                }
            }
            .navigationTitle(existingQuestion == nil ? "New question" : "Edit question")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveAndDismiss() }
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
