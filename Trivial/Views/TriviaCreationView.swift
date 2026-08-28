//
//  TriviaCreationView.swift
//  Trivial
//
//  Multi-step sheet for creating a new user-defined trivia pack.
//  Step 1: choose between "Based on the classic" or "Custom from scratch".
//  Step 2a (classic-based): enter the trivia name only. Categories are fixed.
//  Step 2b (fully custom):  enter the trivia name and six category names.
//

import SwiftUI

struct TriviaCreationView: View {

    let onCreate: (String, [String], TriviaPackType) -> Void

    @Environment(\.dismiss) private var dismiss

    private enum CreationRoute: Hashable {
        case classicBasedName
        case fullyCustom
    }
    @State private var navPath: [CreationRoute] = []

    @State private var classicPackName = ""
    @State private var packName = ""
    @State private var categoryNames: [String] = Array(repeating: "", count: 6)

    private enum Field: Hashable {
        case classicName
        case packName
        case category(Int)
    }
    @FocusState private var focusedField: Field?

    private var isFullyCustomValid: Bool {
        !packName.trimmingCharacters(in: .whitespaces).isEmpty &&
        categoryNames.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    var body: some View {
        NavigationStack(path: $navPath) {
            typeSelectionView
                .navigationDestination(for: CreationRoute.self) { route in
                    switch route {
                    case .classicBasedName: classicNameForm
                    case .fullyCustom:      fullyCustomForm
                    }
                }
        }
    }

    // MARK: - Type selection (step 1)

    private var typeSelectionView: some View {
        List {
            Section {
                typeOptionButton(
                    title:    "Based on the classic",
                    subtitle: "Combines classic questions with yours",
                    iconName: "crown.fill"
                ) {
                    navPath.append(.classicBasedName)
                }

                typeOptionButton(
                    title:    "Custom from scratch",
                    subtitle: "Create your own categories and questions",
                    iconName: "pencil.and.list.clipboard"
                ) {
                    navPath.append(.fullyCustom)
                }
            }
        }
        .navigationTitle("New trivia")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }

    private func typeOptionButton(
        title: LocalizedStringKey,
        subtitle: LocalizedStringKey,
        iconName: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundStyle(.tint)
                    .frame(width: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Classic-based name form (step 2a)

    private var classicNameForm: some View {
        Form {
            Section("Trivia name") {
                TextField("My trivia", text: $classicPackName)
                    .focused($focusedField, equals: .classicName)
                    .submitLabel(.done)
                    .onSubmit { focusedField = nil }
            }

            Section {
                ForEach(TriviaCategory.classicCategories) { cat in
                    HStack(spacing: 12) {
                        Image(systemName: cat.iconName)
                            .foregroundStyle(cat.color)
                            .frame(width: 24)
                        Text(cat.localizedName)
                            .foregroundStyle(.primary)
                    }
                }
            } header: {
                Text("Categories")
            } footer: {
                Text("Classic trivia categories cannot be customized.")
            }
        }
        .navigationTitle("Based on the classic")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Create") { createClassicBased() }
                    .disabled(classicPackName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: - Fully-custom form (step 2b)

    private var fullyCustomForm: some View {
        Form {
            Section {
                TextField("My trivia", text: $packName)
                    .focused($focusedField, equals: .packName)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .category(0) }
            } header: {
                Text("Trivia name")
            }

            Section {
                ForEach(0..<6, id: \.self) { idx in
                    HStack(spacing: 12) {
                        Image(systemName: TriviaPack.customSlotIcons[idx])
                            .foregroundStyle(TriviaPack.customSlotColors[idx])
                            .frame(width: 24)
                        TextField("Category \(idx + 1)", text: $categoryNames[idx])
                            .focused($focusedField, equals: .category(idx))
                            .submitLabel(idx < 5 ? .next : .done)
                            .onSubmit {
                                if idx < 5 {
                                    focusedField = .category(idx + 1)
                                } else {
                                    focusedField = nil
                                }
                            }
                    }
                }
            } header: {
                Text("Categories")
            }
        }
        .navigationTitle("Custom from scratch")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Create") { createFullyCustom() }
                    .disabled(!isFullyCustomValid)
            }
        }
    }

    // MARK: - Actions

    private func createClassicBased() {
        let name = classicPackName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        onCreate(name, [], .classicBased)
        dismiss()
    }

    private func createFullyCustom() {
        let name = packName.trimmingCharacters(in: .whitespaces)
        let cats = categoryNames.map { $0.trimmingCharacters(in: .whitespaces) }
        onCreate(name, cats, .fullyCustom)
        dismiss()
    }
}
