//
//  QuestionSheetView.swift
//  Trivial
//
//  Modal shown after a category is selected: question, countdown, answer.
//  Timer duration is configured externally (default 45 s).
//

import SwiftUI

struct QuestionSheetView: View {

    let category:      TriviaCategory
    let question:      TriviaQuestion
    let timerDuration: Int
    let onClose:       () -> Void

    @State private var remaining: Int
    @State private var revealed = false

    init(
        category: TriviaCategory,
        question: TriviaQuestion,
        timerDuration: Int,
        onClose: @escaping () -> Void
    ) {
        self.category      = category
        self.question      = question
        self.timerDuration = timerDuration
        self.onClose       = onClose
        _remaining         = State(initialValue: timerDuration)
    }

    var body: some View {
        VStack(spacing: 24) {
            header
            timerView
            questionCard

            if revealed {
                answerCard
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            Spacer()
            actionButton
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.backgroundGradient.ignoresSafeArea())
        .task { await runCountdown() }
        .onAppear { HapticsManager.shared.questionPresented() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: category.iconName)
                .font(.system(size: 44))
                .foregroundStyle(.white)
                .frame(width: 88, height: 88)
                .background(category.color, in: Circle())
                .shadow(color: category.color.opacity(0.6), radius: 12, y: 4)
            Text(category.displayName)
                .font(.title2.bold())
                .foregroundStyle(AppTheme.primaryText)
        }
        .padding(.top, 12)
        .accessibilityElement(children: .combine)
    }

    private var timerView: some View {
        VStack(spacing: 8) {
            Text(revealed ? "Respuesta revelada" : "\(remaining) s")
                .font(.headline.monospacedDigit())
                .foregroundStyle(revealed ? AppTheme.secondaryText : AppTheme.primaryText)
            ProgressView(value: Double(remaining), total: Double(timerDuration))
                .tint(category.color)
        }
        .accessibilityLabel(
            revealed ? "Respuesta revelada" : "Quedan \(remaining) segundos"
        )
    }

    private var questionCard: some View {
        Text(question.question)
            .font(.title3.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(AppTheme.primaryText)
            .frame(maxWidth: .infinity)
            .padding(20)
            .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(AppTheme.cardBorder, lineWidth: 1)
            )
    }

    private var answerCard: some View {
        VStack(spacing: 8) {
            Text("Respuesta")
                .font(.caption.bold())
                .foregroundStyle(AppTheme.secondaryText)
            Text(question.answer)
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(AppTheme.primaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(category.color.opacity(0.25), in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(category.color, lineWidth: 2)
        )
    }

    @ViewBuilder
    private var actionButton: some View {
        if revealed {
            Button(action: onClose) {
                Text("Cerrar")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(category.color)
            .accessibilityLabel("Cerrar la pregunta")
        } else {
            Button { reveal() } label: {
                Text("Mostrar respuesta")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(category.color)
            .accessibilityLabel("Mostrar la respuesta")
        }
    }

    // MARK: - Timer

    private func runCountdown() async {
        remaining = timerDuration
        revealed  = false
        while remaining > 0 {
            if revealed { return }
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            if revealed { return }
            remaining -= 1
        }
        reveal()
    }

    private func reveal() {
        guard !revealed else { return }
        withAnimation(.easeInOut) { revealed = true }
    }
}
