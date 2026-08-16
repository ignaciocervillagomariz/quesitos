//
//  CategoryQuestionListView.swift
//  Trivial
//
//  Displays all questions in a single category of a custom trivia pack.
//  Supports swipe-to-delete (with confirmation) and tap-to-edit.
//

import SwiftUI

struct CategoryQuestionListView: View {

    let pack: TriviaPack
    let category: TriviaCategory
    let questionStore: CustomQuestionStore
    let historyStore: QuestionHistoryStore

    @State private var showAddQuestion   = false
    @State private var questionToEdit: TriviaQuestion? = nil
    @State private var questionToDelete: TriviaQuestion? = nil

    private var questions: [TriviaQuestion] {
        questionStore.questions(forPackID: pack.id, categoryID: category.id)
    }

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient.ignoresSafeArea()

            if questions.isEmpty {
                emptyState
            } else {
                questionList
            }
        }
        .navigationTitle(category.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddQuestion = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Añadir pregunta")
            }
        }
        // Sheet: add new question in this category.
        .sheet(isPresented: $showAddQuestion) {
            QuestionEditorView(
                categories: pack.categories,
                initialCategory: category,
                existingQuestion: nil
            ) { question in
                questionStore.add(question, packID: pack.id)
            }
        }
        // Sheet: edit an existing question.
        .sheet(item: $questionToEdit) { question in
            QuestionEditorView(
                categories: pack.categories,
                initialCategory: pack.categories.first(where: { $0.id == question.category }),
                existingQuestion: question
            ) { updated in
                handleUpdate(updated, original: question)
            }
        }
        // Alert: confirm delete.
        .alert("Eliminar pregunta", isPresented: Binding(
            get: { questionToDelete != nil },
            set: { if !$0 { questionToDelete = nil } }
        )) {
            Button("Eliminar", role: .destructive) {
                if let q = questionToDelete { deleteQuestion(q) }
                questionToDelete = nil
            }
            Button("Cancelar", role: .cancel) { questionToDelete = nil }
        } message: {
            Text("Esta acción no se puede deshacer.")
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("Aún no hay preguntas en esta categoría")
                .font(.headline)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button {
                showAddQuestion = true
            } label: {
                Label("Añadir pregunta", systemImage: "plus.circle.fill")
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
        }
    }

    // MARK: - Question list

    private var questionList: some View {
        List {
            ForEach(questions) { question in
                Button { questionToEdit = question } label: {
                    questionRowContent(question)
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 5, leading: 20, bottom: 5, trailing: 20))
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        questionToDelete = question
                    } label: {
                        Label("Eliminar", systemImage: "trash")
                    }
                    Button { questionToEdit = question } label: {
                        Label("Editar", systemImage: "pencil")
                    }
                    .tint(.orange)
                }
                .accessibilityLabel(question.question)
                .accessibilityHint("Toca para editar, desliza para más opciones")
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private func questionRowContent(_ question: TriviaQuestion) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(question.question)
                    .font(.body)
                    .foregroundStyle(AppTheme.primaryText)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)

                if let diff = question.difficulty {
                    difficultyBadge(for: diff)
                }
            }

            Spacer()

            Image(systemName: "pencil")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .padding(16)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.cardBorder, lineWidth: 1))
    }

    private func difficultyBadge(for difficulty: String) -> some View {
        let (label, color): (String, Color) = switch difficulty {
        case "facil":   ("Fácil", Color.green)
        case "media":   ("Media", Color.orange)
        case "dificil": ("Difícil", Color.red)
        default:        (difficulty, Color.gray)
        }
        return Text(label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.85), in: Capsule())
    }

    // MARK: - Actions

    private func handleUpdate(_ updated: TriviaQuestion, original: TriviaQuestion) {
        // If the question moved to a different category, clear its history entry
        // in the old category so it can be drawn normally in the new one.
        if updated.category != original.category {
            historyStore.removeUsedID(
                id: original.id,
                packID: pack.id,
                categoryID: original.category
            )
        }
        questionStore.update(updated, packID: pack.id)
    }

    private func deleteQuestion(_ question: TriviaQuestion) {
        questionStore.delete(questionID: question.id, packID: pack.id)
        historyStore.removeUsedID(
            id: question.id,
            packID: pack.id,
            categoryID: question.category
        )
    }
}
