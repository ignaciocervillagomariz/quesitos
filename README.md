# Quesitos

Quesitos is a lightweight iOS trivia companion designed to be used alongside a physical trivia board game and playing pieces. Rather than relying on printed question cards, Quesitos delivers questions digitally — keeping sets fresh, shareable, and fully personalizable.

The app ships with the complete set of classic trivia categories and bundled questions. Users can also create their own custom trivia packs and share them with friends via the built-in `.queso` export format.

---

## Features

### Classic Trivia
- Six standard categories: **Geografía, Historia, Ciencia, Arte y literatura, Entretenimiento, Deportes**.
- A bundled set of questions decoded from a local JSON resource at launch — no network required.

### Custom Trivia
Two custom pack types:
- **Classic-based** — reuses the six standard categories and mixes bundled classic questions with user-authored ones at a configurable frequency.
- **Fully custom** — six user-defined category names; questions are authored entirely by the user.
- Add, edit, and delete individual questions at any time.
- Questions optionally carry a difficulty tag (Easy / Medium / Hard) that integrates with the in-game difficulty filter.

### Gameplay
- Interactive six-sector **category wheel**:
  - Drag to rotate manually; haptic selection feedback fires as each sector passes the pointer.
  - Flick to spin randomly; the wheel decelerates with an ease-out curve and lands on a random sector after 3–5 full rotations.
  - Tap a sector directly to snap to it with a spring animation.
  - A settle-pulse animation highlights the selected sector on landing.
- A **question sheet** appears after the wheel settles:
  - Configurable countdown timer (15 / 30 / 45 / 60 / 90 s; default 45 s).
  - **Mostrar respuesta** button reveals the answer before the timer expires.
  - Answer auto-reveals when the countdown reaches zero.
  - A progress bar reflects remaining time.
  - Haptic success notification when the sheet appears.
- **Non-repeating questions**: used question IDs are tracked per pack and category. A question is never offered again until the entire eligible set for that category is exhausted. Reset at any time from the in-game menu.

### Settings (per pack)
- **Difficulty filter** — All (default), Easy, Medium, Hard. Shown only when at least one question in the pack carries a difficulty tag.
- **Timer duration** — 15, 30, 45, 60, or 90 seconds.
- **Custom-question frequency** (classic-based packs only) — controls the probability of drawing a custom question versus a bundled one (see [Custom Trivia](#custom-trivia)).

### Import & Export
- Export any user-created trivia pack as a `.queso` file and share it through the native iOS share sheet (AirDrop, Files, Messages, etc.).
- Import `.queso` files from the system file picker, from Files, or by tapping a file received via AirDrop.
- Full preview and validation before any data is written.

### Other
- Rename and delete custom packs from the home screen context menu.
- Light Mode and Dark Mode support.
- `accessibilityReduceMotion` respected — wheel animations are skipped immediately when the system setting is active.
- Sector accessibility labels for VoiceOver.
- No internet connection, backend, or account required.

---

## How It Works

### 1. Launching the App
The home screen shows **Trivial clásico** (the built-in read-only pack) and a **Mis Trivials** section listing any custom packs. Two buttons sit below the list: **Crear nuevo trivial** and **Importar trivial**.

### 2. Selecting a Trivia Pack
Tap **Trivial clásico** to go directly to the game wheel. Tap a custom pack to open its management screen first.

### 3. Creating a Custom Trivia
Tap **Crear nuevo trivial** and choose a pack type:
- **Basado en el clásico** — enter a name; the six classic categories are assigned automatically.
- **Personalizado desde cero** — enter a name and names for all six categories.

### 4. Adding Questions
From the pack's management screen, tap **+** or open the options menu (⋯) and choose **Añadir pregunta**. Fill in the question text, answer, category, and an optional difficulty level. Navigate into any category row to see its full question list, edit entries by tapping them, or delete by swiping.

### 5. Starting a Game
Tap **Jugar** from the custom pack management screen, or tap the classic pack card directly on the home screen. The game wheel fills the screen.

### 6. Selecting a Category with the Wheel
Drag the wheel to rotate it manually, or flick it to spin freely. The white pointer at the top marks the active sector. A selection haptic fires on each sector crossing during a drag. When the wheel stops, the highlighted sector is selected automatically.

### 7. Receiving a Question
A sheet slides up with the selected category's icon, a countdown timer, and the question text.

### 8. Using the Timer and Revealing the Answer
The timer counts down from the configured duration. Tap **Mostrar respuesta** to reveal the answer early, or wait for the countdown to reach zero — it auto-reveals. Tap **Cerrar** to dismiss and return to the wheel.

### 9. Continuing While Avoiding Repeats
The answered question is marked as used. It will not appear again in the same session for that category. When all eligible questions in a category are exhausted, the app shows an alert offering to reset that category's history. The full history for a pack can also be wiped from the in-game options menu (**Reiniciar preguntas usadas**).

---

## Custom Trivia

### Classic-based (`classicBased`)
Reuses the six standard categories — Geografía, Historia, Ciencia, Arte y literatura, Entretenimiento, and Deportes. During gameplay, the question engine selects from both the local bundled classic bank and any custom questions the user has added.

The **custom-question frequency** setting controls the probability that a custom question is preferred when both sources have eligible questions:

| Setting | Custom question probability |
|---|---|
| Ocasionales | ~25 % |
| Equilibradas | ~50 % (default) |
| Frecuentes | ~75 % |
| Solo personalizadas | 100 % — no classic fallback |

When the preferred source has no eligible questions (history exhaustion or difficulty mismatch), the engine falls back to the other source — except in **Solo personalizadas** mode, which never falls back to bundled questions.

### Fully Custom (`fullyCustom`)
Six categories with user-defined names. Only user-authored questions are used; there is no bundled bank for fully-custom packs.

---

## Questions

Each question is a simple record with the following fields:

| Field | Type | Description |
|---|---|---|
| `id` | `String` | UUID string. Used internally for history tracking; not shown in the UI. |
| `question` | `String` | The question text displayed to players. |
| `answer` | `String` | The answer text revealed on request or when the timer expires. |
| `category` | `String` | Stable category identifier linking the question to its wheel sector. |
| `difficulty` | `String?` | Optional. One of `"facil"`, `"media"`, or `"dificil"`. `nil` means untagged. |

Bundled classic questions and user-authored custom questions share the same `TriviaQuestion` model. The difficulty filter is only shown in the settings UI when at least one question in the active pack has a non-`nil` difficulty value.

---

## Import & Export

### The `.queso` Format
`.queso` files are UTF-8 JSON documents with a versioned schema. They are minimal, human-readable, and forward-compatible — files from a newer version of Quesitos are rejected gracefully rather than decoded incorrectly.

**Example structure:**

```json
{
  "app": "Quesitos",
  "exportedAt": "2026-08-16T10:00:00Z",
  "schemaVersion": 1,
  "trivia": {
    "categories": [
      { "id": "category_0", "name": "Historia local" },
      { "id": "category_1", "name": "Gastronomía" }
    ],
    "customQuestionFrequency": null,
    "name": "Mi pueblo",
    "questions": [
      {
        "answer": "En el siglo XIII.",
        "categoryID": "category_0",
        "difficulty": null,
        "id": "question_0",
        "question": "¿Cuándo se fundó el pueblo?"
      }
    ],
    "type": "fullyCustom"
  }
}
```

Key design decisions:
- **`schemaVersion`** enables safe forward-compatibility checks. An unsupported version triggers a clear Spanish error message instead of a corrupt import.
- **Category IDs in the file are transport-only.** New local identifiers are generated on import to prevent collisions when the same file is imported multiple times or onto different devices.
- For classic-based packs, the exported category IDs match the stable classic category identifiers (`"geografia"`, `"historia"`, etc.) so the receiving device maps them correctly.
- **The bundled classic question bank is never included in `.queso` files.** Classic-based packs export only the user-authored custom questions. The receiving Quesitos app supplies classic questions from its own bundle.
- **`customQuestionFrequency`** is present only for classic-based packs; `null` for fully-custom packs.

### Exporting
From a custom pack's management screen, open the **options menu (⋯)** and tap **Compartir trivial**. Quesitos encodes the pack, writes it to a temporary location as `<Pack name>.queso`, and presents the native iOS share sheet. The file can be sent via AirDrop, Messages, Mail, saved to Files, or shared through any app the system offers.

### Importing
From the home screen, tap **Importar trivial** to open the system file picker. Alternatively, tap a `.queso` file received via AirDrop or opened from the Files app — iOS passes it directly to Quesitos via the document-open mechanism.

Both paths feed the same import pipeline:
1. File is read and decoded.
2. Content is validated (schema version, required fields, category uniqueness, question integrity, difficulty values, text length limits, etc.).
3. A **preview sheet** shows the pack name, type, per-category question counts, and custom-question frequency (for classic-based packs).
4. If a pack with the same name already exists, a warning appears and the import is offered as a copy (`Mi trivial (2)`, `Mi trivial (3)`, etc.).
5. Tapping **Importar** persists the pack with new local identifiers and an empty question history.
6. Invalid files show a user-friendly Spanish error and are never partially saved.

---

## Data & Storage

Quesitos stores all data **locally on the device**. No network connection, backend service, account, or cloud synchronisation is involved.

| Data | Storage |
|---|---|
| User-created pack list | `Application Support/trivial_custom_packs.json` |
| Custom questions (per pack) | `Application Support/trivial_questions_<packID>.json` |
| Game settings (difficulty / timer / frequency) | `UserDefaults` — key prefix `gameSettings.<packID>` |
| Question history (used IDs per pack + category) | `UserDefaults` — key prefix `usedQuestions.<packID>.<categoryID>` |
| Bundled classic questions | Read-only JSON resource compiled into the app bundle |

---

## Architecture

Quesitos is a pure SwiftUI application. State management uses Swift's `@Observable` macro. There is no SwiftData, Core Data, or Combine in the project.

### Views

| View | Responsibility |
|---|---|
| `HomeView` | Home screen: classic pack card, custom pack list, create/import buttons, rename/delete context menu. |
| `TriviaCreationView` | Multi-step sheet: choose pack type → enter name + categories. |
| `CustomPackDetailView` | Pack management: question count, play button, per-category list, share action, add-question shortcut. |
| `CategoryQuestionListView` | All questions in one category; supports add, tap-to-edit, and swipe-to-delete. |
| `QuestionEditorView` | Reusable sheet for creating or editing a single question (text, answer, category, difficulty). |
| `GameView` | Game screen: hosts the wheel, settings sheet, question sheet, and all game alerts. |
| `CategoryWheelView` | Interactive six-sector wheel with drag, flick, and tap gestures; live sector highlighting and haptic feedback. |
| `QuestionSheetView` | Question modal: countdown timer, question text, answer reveal, close button. |
| `GameSettingsView` | Per-pack settings: difficulty filter, timer, custom-question frequency (classic-based only). |
| `TriviaImportPreviewView` | Decoded `.queso` preview before the user confirms import. |

### ViewModels

| ViewModel | Responsibility |
|---|---|
| `GameViewModel` | Drives a game session: delegates question selection to `LocalQuestionProvider`, owns `GameSettings`, surfaces sheet and alert state. |

### Services

| Service | Responsibility |
|---|---|
| `TriviaStore` | Observable store for the custom pack list; persists as JSON in Application Support. |
| `CustomQuestionStore` | Persists and caches user-authored questions per pack (one JSON file per pack). |
| `QuestionHistoryStore` | Tracks used question IDs per pack + category in `UserDefaults`. |
| `GameSettingsStore` | Saves and loads per-pack `GameSettings` from `UserDefaults`. |
| `LocalQuestionProvider` | Implements the `QuestionProvider` protocol; routes selection by pack type, applies difficulty and history filters, and handles probabilistic mixing of classic and custom questions. |
| `TriviaExportService` | Builds a `TriviaExportPackage` from a `TriviaPack` and encodes it as UTF-8 JSON. |
| `TriviaImportService` | Validates a `.queso` URL; decodes, validates, and persists the pack on user confirmation. |
| `HapticsManager` | Singleton wrapping `UISelectionFeedbackGenerator` and `UIImpactFeedbackGenerator` for all wheel and question haptics. |
| `ShareSheetPresenter` | Finds the topmost `UIViewController` in the active window scene and presents `UIActivityViewController` with the exported file. |

### Models

| Model | Role |
|---|---|
| `TriviaPack` | A trivia pack (built-in or custom): ID, name, categories, pack type. |
| `TriviaCategory` | A category: stable string ID, display name, SF Symbol icon, and `Color`. |
| `TriviaQuestion` | A question record: ID, question, answer, category ID, optional difficulty. |
| `TriviaPackType` | Enum: `classicBased` or `fullyCustom`. |
| `GameSettings` | Per-pack gameplay settings: difficulty, timer duration, custom-question frequency. |
| `TriviaExportPackage` and nested DTOs | Transport-only `Codable` types for the `.queso` format — intentionally separate from persistence models. |

### Navigation

`ContentView` owns the root `NavigationStack`. Selecting the classic pack pushes `GameView` directly; selecting a custom pack pushes `CustomPackDetailView`. The import flow is managed at the `ContentView` level so both the in-app file picker and the `onOpenURL` document-opening path share the same validation and preview pipeline.

---

## Technologies

| Technology | Usage |
|---|---|
| **Swift** | Primary language (Swift 5.0) |
| **SwiftUI** | All UI, navigation, state management, and animations |
| **Foundation** | `Codable`, `JSONEncoder` / `JSONDecoder`, `FileManager`, `UserDefaults`, `UUID`, `Task` |
| **UIKit** | `UIActivityViewController` (share sheet), `UISelectionFeedbackGenerator` / `UIImpactFeedbackGenerator` / `UINotificationFeedbackGenerator` (haptics), `UIWindowScene` (key window access) |
| **UniformTypeIdentifiers** | `UTType` definition for the `.queso` format (`iCervi.Trivial.queso`) |

No third-party dependencies are used.

---

## Project Structure

```
Trivial/
├── Info.plist                          # UTType export declaration, document types, display name
├── Trivial.xcodeproj/
└── Trivial/
    ├── Models/
    │   ├── TriviaPack.swift            # Pack model, TriviaPackType, built-in pack, color palette
    │   ├── TriviaCategory.swift        # Category model, classic category definitions
    │   ├── TriviaQuestion.swift        # Question model (shared by bundled + custom sources)
    │   └── GameSettings.swift          # Difficulty, TimerOption, CustomQuestionFrequency
    ├── Services/
    │   ├── TriviaStore.swift           # Observable custom-pack list + JSON persistence
    │   ├── CustomQuestionStore.swift   # Per-pack custom question persistence + in-memory cache
    │   ├── QuestionHistoryStore.swift  # UserDefaults-backed used-question tracking
    │   ├── GameSettingsStore.swift     # UserDefaults-backed per-pack settings
    │   ├── QuestionProvider.swift      # Protocol + QuestionProviderError
    │   ├── LocalQuestionProvider.swift # Question selection: filtering, mixing, history
    │   ├── HapticsManager.swift        # Centralised UIKit haptic feedback
    │   ├── TriviaExportPackage.swift   # .queso Codable DTOs + UTType declaration
    │   ├── TriviaExportService.swift   # Builds and encodes export packages
    │   └── TriviaImportService.swift   # Validates, previews, and persists imported packages
    ├── ViewModels/
    │   └── GameViewModel.swift         # Game session state and question dispatch
    ├── Views/
    │   ├── HomeView.swift
    │   ├── TriviaCreationView.swift
    │   ├── CustomPackDetailView.swift
    │   ├── CategoryQuestionListView.swift
    │   ├── QuestionEditorView.swift
    │   ├── GameView.swift
    │   ├── CategoryWheelView.swift     # Wheel geometry, gestures, animations, live highlighting
    │   ├── QuestionSheetView.swift
    │   ├── GameSettingsView.swift
    │   ├── TriviaImportPreviewView.swift
    │   └── ShareSheet.swift            # ShareSheetPresenter: UIActivityViewController via top VC
    ├── Theme/
    │   └── AppTheme.swift              # Color palette and styling constants
    ├── Resources/
    │   └── classic_questions.json      # Bundled classic question bank
    ├── ContentView.swift               # Root NavigationStack + import flow state + onOpenURL
    └── TrivialApp.swift                # @main App entry point
```

---

## Requirements

| Requirement | Value |
|---|---|
| iOS | 26.5 or later |
| Swift | 5.0 |
| Xcode | Xcode with iOS 26.5 SDK support |

---

## Installation & Development

```bash
# Clone the repository
git clone <repository-url>
cd <repository-folder>
```

1. Open `Trivial/Trivial.xcodeproj` in Xcode.
2. Select an iPhone or iPad simulator (or connect a physical device) from the scheme selector.
3. Press **⌘R** to build and run.

No additional configuration, package downloads, or API keys are required. The project has no external dependencies.

> **Signing:** If Xcode prompts for a development team, open the target's *Signing & Capabilities* tab and select your Apple Developer account. Automatic signing handles provisioning.

---

## Offline & Privacy

Quesitos works entirely **offline**. No network request is ever made by the app.

User-created questions and trivia packs remain on the device at all times. They leave the device only when the user explicitly chooses to share a `.queso` file through the iOS share sheet. The content of that file is limited to the trivia the user intentionally exports — question text, answers, category names, and pack configuration. No device identifiers, account information, filesystem paths, usage data, or game history is included in exported files.

---

## Roadmap

The following are potential future improvements. None of these features are currently implemented:

- **iCloud sync** — synchronise custom packs and question history across a user's devices via CloudKit.
- **Rich question types** — support for images alongside text questions.
- **Score tracking** — an optional points system complementing the physical game pieces.
- **Wheel customisation** — user-defined sector colors for fully-custom packs.
- **Per-category statistics** — view history depth and reset individual categories without resetting the whole pack.
- **Localisation** — English and other language UI in addition to the current Spanish.

---

## License

No license has currently been specified for this project.

---

## Design

Quesitos follows a focused, game-first design philosophy:

- **Always-dark game background** — a deep blue-to-black gradient keeps attention on the wheel and question content during play. Standard system surfaces (settings, forms, editors) adapt automatically to the device's Light or Dark appearance setting, using semantic SwiftUI colors.
- **Circular trivia wheel** — directly inspired by classic board game mechanics. Six color-coded sectors correspond to the six categories. The wheel responds to natural drag and flick gestures, reflecting the physical feel of spinning a real game spinner. Sector labels counter-rotate to remain screen-upright at all times.
- **Haptic feedback** — four distinct haptic events: a selection tick on every sector crossing during a drag, a medium impact on a slow snap, a heavy impact when the wheel lands after a flick, and a success notification when a question appears.
- **Native iOS patterns** — `NavigationStack`, sheets, alerts, `Form`, `List`, swipe actions, and the system file picker ensure the app feels familiar on any iPhone or iPad.
- **Quick-use focus** — the core loop (select pack → spin wheel → read question → reveal answer → close) is designed to require the fewest possible taps, minimising interruption of the physical board game.
