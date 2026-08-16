//
//  AppTheme.swift
//  Trivial
//
//  Centralized color palette and styling constants.
//  Keep every hardcoded color here so views stay free of magic values.
//

import SwiftUI

enum AppTheme {

    // MARK: - App background (always dark – gradient is not adaptive)

    static let backgroundTop = Color(red: 0.09, green: 0.10, blue: 0.20)
    static let backgroundBottom = Color(red: 0.04, green: 0.05, blue: 0.10)

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [backgroundTop, backgroundBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Text on dark gradient backgrounds (always dark → always white)

    static let primaryText   = Color.white
    static let secondaryText = Color.white.opacity(0.72)

    // MARK: - Text on adaptive system surfaces (Form, alerts, system sheets)

    static let adaptivePrimaryText   = Color.primary
    static let adaptiveSecondaryText = Color.secondary

    // MARK: - Surfaces on dark gradient

    static let cardBackground = Color.white.opacity(0.08)
    static let cardBorder     = Color.white.opacity(0.14)

    // MARK: - Wheel

    static let wheelRing           = Color.white.opacity(0.18)
    static let wheelBorder         = Color.white.opacity(0.10)
    static let wheelOuterRingBright = Color.white.opacity(0.42)
    static let wheelOuterRingDim    = Color.white.opacity(0.11)
    static let sectorBorder        = Color.white.opacity(0.30)
    static let activeSectorBorder  = Color.white
    static let pointer             = Color.white
    static let hubHighlight        = Color.white.opacity(0.22)
    static let sectorHighlight     = Color.white.opacity(0.13)

    // MARK: - Classic category colors

    // Each color is saturated enough for a game wheel and
    // provides sufficient contrast with white labels.
    static let geografia       = Color(red: 0.20, green: 0.55, blue: 0.92)   // vivid blue
    static let historia        = Color(red: 0.93, green: 0.76, blue: 0.10)   // golden amber – clearly different from deportes
    static let ciencia         = Color(red: 0.18, green: 0.72, blue: 0.50)   // emerald green
    static let arteLiteratura  = Color(red: 0.60, green: 0.38, blue: 0.88)   // violet
    static let entretenimiento = Color(red: 0.92, green: 0.28, blue: 0.60)   // magenta/pink
    static let deportes        = Color(red: 0.95, green: 0.32, blue: 0.18)   // strong orange-red – clearly different from historia
}
