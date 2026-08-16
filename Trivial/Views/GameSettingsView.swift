//
//  GameSettingsView.swift
//  Trivial
//
//  Per-pack settings sheet: difficulty filter, timer duration, and (for
//  classic-based packs only) custom-question frequency.
//

import SwiftUI

struct GameSettingsView: View {

    @Binding var settings: GameSettings
    let supportsDifficulty: Bool
    /// True only for user-created classic-based packs. Controls visibility of
    /// the custom-question frequency section.
    let isClassicBased: Bool
    /// Whether the pack has at least one custom question. Used to surface a
    /// hint when "Solo personalizadas" is selected on an empty pack.
    let hasCustomQuestions: Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {

                    if supportsDifficulty {
                        settingsSection("Dificultad", icon: "slider.horizontal.3") {
                            ForEach(Difficulty.allCases) { d in
                                optionRow(d.displayName,
                                          isSelected: settings.difficulty == d) {
                                    settings.difficulty = d
                                }
                            }
                        }
                    }

                    settingsSection("Tiempo por pregunta", icon: "timer") {
                        ForEach(TimerOption.allCases) { t in
                            optionRow(t.displayName,
                                      isSelected: settings.timer == t) {
                                settings.timer = t
                            }
                        }
                    }

                    if isClassicBased {
                        settingsSection("Preguntas personalizadas", icon: "star.fill") {
                            ForEach(CustomQuestionFrequency.allCases) { freq in
                                optionRow(freq.displayName,
                                          subtitle: freq.description,
                                          isSelected: settings.customFrequency == freq) {
                                    settings.customFrequency = freq
                                }
                            }

                            if settings.customFrequency == .customOnly && !hasCustomQuestions {
                                Text("Añade preguntas propias para usar este modo.")
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .padding(.horizontal, 4)
                                    .padding(.top, 2)
                            }
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .background(AppTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Section builder

    private func settingsSection<Content: View>(
        _ title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)
            content()
        }
    }

    // MARK: - Option row

    private func optionRow(
        _ label: String,
        subtitle: String? = nil,
        isSelected: Bool,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: subtitle != nil ? 2 : 0) {
                    Text(label)
                        .font(.body.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(AppTheme.primaryText)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? AppTheme.primaryText : AppTheme.secondaryText)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                isSelected ? Color.white.opacity(0.13) : AppTheme.cardBackground,
                in: RoundedRectangle(cornerRadius: 14)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(
                        isSelected ? AppTheme.wheelOuterRingBright : AppTheme.cardBorder,
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
