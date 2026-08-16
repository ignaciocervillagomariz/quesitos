//
//  TriviaCreationView.swift
//  Trivial
//
//  Multi-step sheet for creating a new user-defined trivia pack.
//  Step 1: choose between "Basado en el clásico" or "Personalizado desde cero".
//  Step 2a (classic-based): enter the trivia name only. Categories are fixed.
//  Step 2b (fully custom):  enter the trivia name and six category names.
//

import SwiftUI

struct TriviaCreationView: View {

    let onCreate: (String, [String], TriviaPackType) -> Void

    @Environment(\.dismiss) private var dismiss

    // Navigation state inside the sheet.
    private enum CreationRoute: Hashable {
        case classicBasedName
        case fullyCustom
    }
    @State private var navPath: [CreationRoute] = []

    // Fields for the classic-based name form.
    @State private var classicPackName = ""

    // Fields for the fully-custom form (preserves existing flow and validation).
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
                    title:    "Basado en el clásico",
                    subtitle: "Combina las preguntas clásicas con las tuyas",
                    iconName: "crown.fill"
                ) {
                    navPath.append(.classicBasedName)
                }

                typeOptionButton(
                    title:    "Personalizado desde cero",
                    subtitle: "Crea tus propias categorías y preguntas",
                    iconName: "pencil.and.list.clipboard"
                ) {
                    navPath.append(.fullyCustom)
                }
            }
        }
        .navigationTitle("Nuevo trivial")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
        }
    }

    private func typeOptionButton(
        title: String,
        subtitle: String,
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
            Section("Nombre del trivial") {
                TextField("Mi trivial", text: $classicPackName)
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
                        Text(cat.displayName)
                            .foregroundStyle(.primary)
                    }
                }
            } header: {
                Text("Categorías")
            } footer: {
                Text("Las categorías del trivial clásico no se pueden personalizar.")
            }
        }
        .navigationTitle("Basado en el clásico")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Crear") { createClassicBased() }
                    .disabled(classicPackName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: - Fully-custom form (step 2b)

    private var fullyCustomForm: some View {
        Form {
            Section {
                TextField("Mi trivial", text: $packName)
                    .focused($focusedField, equals: .packName)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .category(0) }
            } header: {
                Text("Nombre del trivial")
            }

            Section {
                ForEach(0..<6, id: \.self) { idx in
                    HStack(spacing: 12) {
                        Image(systemName: TriviaPack.customSlotIcons[idx])
                            .foregroundStyle(TriviaPack.customSlotColors[idx])
                            .frame(width: 24)
                        TextField("Categoría \(idx + 1)", text: $categoryNames[idx])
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
                Text("Categorías")
            }
        }
        .navigationTitle("Personalizado desde cero")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Crear") { createFullyCustom() }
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
