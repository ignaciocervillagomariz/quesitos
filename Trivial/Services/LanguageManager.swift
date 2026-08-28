//
//  LanguageManager.swift
//  Trivial
//
//  Manages the active app language. Stored in UserDefaults so the override
//  persists across launches. Injected at the root as an @Observable environment
//  object; the companion .environment(\.locale, ...) injection causes all
//  SwiftUI Text("key") views to re-resolve strings instantly on change.
//

import Foundation
import SwiftUI

@Observable
final class LanguageManager {

    static let shared = LanguageManager()

    private static let defaultsKey = "appLanguage"

    /// Persisted preference: "system", "en", or "es".
    var preference: String {
        didSet {
            UserDefaults.standard.set(preference, forKey: Self.defaultsKey)
        }
    }

    private init() {
        preference = UserDefaults.standard.string(forKey: Self.defaultsKey) ?? "system"
    }

    /// The two-letter language code that is actually active.
    /// Falls back to "en" for any system language other than Spanish.
    var activeLanguageCode: String {
        switch preference {
        case "en", "es": return preference
        default:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.lowercased().hasPrefix("es") ? "es" : "en"
        }
    }

    /// A `Locale` wrapping the active language, suitable for injection into
    /// `.environment(\.locale, ...)` so `Text("key")` resolves automatically.
    var locale: Locale {
        Locale(identifier: activeLanguageCode)
    }

    /// Looks up a String Catalog key using the active language.
    /// Falls back to the key itself if no bundle / translation is found.
    func localizedString(_ key: String) -> String {
        let lang = activeLanguageCode
        if let path = Bundle.main.path(forResource: lang, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            let result = bundle.localizedString(forKey: key, value: nil, table: "Localizable")
            if result != key { return result }
        }
        // Try English bundle as fallback.
        if let path = Bundle.main.path(forResource: "en", ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: key, value: key, table: "Localizable")
        }
        return key
    }
}
