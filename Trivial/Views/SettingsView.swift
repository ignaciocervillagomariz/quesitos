//
//  SettingsView.swift
//  Trivial
//
//  In-app settings: language override and any future global preferences.
//  Language changes take effect immediately — no restart needed.
//

import SwiftUI

struct SettingsView: View {

    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    languageRow("System", tag: "system",    subtitle: Text("Follows your device setting"))
                    languageRow("English", tag: "en",        subtitle: nil)
                    languageRow("Español", tag: "es",        subtitle: nil)
                } header: {
                    Label("Language", systemImage: "globe")
                } footer: {
                    Text("Language changes apply immediately.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func languageRow(
        _ label: String,
        tag: String,
        subtitle: Text?
    ) -> some View {
        Button {
            languageManager.preference = tag
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .foregroundStyle(.primary)
                    if let subtitle {
                        subtitle
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if languageManager.preference == tag {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                        .fontWeight(.semibold)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
