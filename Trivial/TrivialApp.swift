//
//  TrivialApp.swift
//  Trivial
//

import SwiftUI

@main
struct TrivialApp: App {

    @State private var languageManager = LanguageManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                // Provides LanguageManager to all views for direct observation.
                .environment(languageManager)
                // Injects the active locale so Text("key") resolves immediately
                // on language changes without requiring an app restart.
                .environment(\.locale, languageManager.locale)
        }
    }
}
