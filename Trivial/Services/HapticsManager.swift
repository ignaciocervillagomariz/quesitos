//
//  HapticsManager.swift
//  Trivial
//
//  Centralizes all haptic feedback using UIKit generators.
//  Call from the main actor only (the whole app is @MainActor by default).
//

import UIKit

final class HapticsManager {

    static let shared = HapticsManager()

    private let selection  = UISelectionFeedbackGenerator()
    private let light      = UIImpactFeedbackGenerator(style: .light)
    private let medium     = UIImpactFeedbackGenerator(style: .medium)
    private let heavy      = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    private init() { selection.prepare() }

    /// Active sector under the pointer changed during a drag.
    func sectorChanged() {
        selection.selectionChanged()
        selection.prepare()
    }

    /// Wheel snapped to a sector after a slow drag or tap alignment.
    func snapLanding() { medium.impactOccurred() }

    /// Wheel settled after a fast flick.
    func flickLanding() { heavy.impactOccurred() }

    /// User tapped a sector directly (fires before alignment animation).
    func tapSelection() { light.impactOccurred() }

    /// Question sheet became visible.
    func questionPresented() { notification.notificationOccurred(.success) }
}
