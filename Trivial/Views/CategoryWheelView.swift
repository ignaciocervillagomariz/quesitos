//
//  CategoryWheelView.swift
//  Trivial
//
//  Interactive wheel: six sectors, drag/flick/snap/tap, upright labels,
//  polished visuals and HapticsManager-driven feedback.
//
//  Angle convention ("my-angle"): 0° = top, clockwise positive.
//  Converted to SwiftUI angle with `myAngle - 90`.
//

import SwiftUI

struct CategoryWheelView: View {

    let categories: [TriviaCategory]
    /// Called once the wheel has fully settled on a category.
    let onSelect: (TriviaCategory) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Current wheel rotation in degrees (clockwise positive).
    @State private var rotation: Double = 0
    // Scale driven by the settle-pulse animation.
    @State private var activeScale: CGFloat = 1.0
    // Reference-type tracker for haptic deduplication across animation frames.
    @State private var hapticTracker = HapticTracker()

    // Drag state.
    @State private var lastAngle: Double?
    @State private var lastMoveTime = Date()
    @State private var velocity: Double = 0        // deg/s at last touch event
    @State private var startLocation: CGPoint = .zero
    @State private var didMove = false

    // Blocks new interactions while an animation is running.
    @State private var isSpinning = false
    // Which kind of interaction is in flight (drives the landing haptic).
    @State private var pendingKind: InteractionKind = .snap

    private enum InteractionKind { case tap, snap, flick }

    private var count: Int { max(categories.count, 1) }
    private var sweep: Double { 360.0 / Double(count) }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                wheel(size: size)
                    .rotationEffect(.degrees(rotation))
                    // Transparent observer: fires its animatableData setter on every
                    // rendered frame while the wheel animates, giving live sector values.
                    .modifier(SpinObserver(
                        rotation: rotation,
                        isSpinning: isSpinning,
                        count: count,
                        sweep: sweep,
                        hapticTracker: hapticTracker
                    ))
                    .gesture(dragGesture(size: size))

                pointer(size: size)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    // MARK: - Wheel

    private func wheel(size: CGFloat) -> some View {
        let labelWidth = min(size * 0.24, 104)

        return ZStack {
            // ── Sectors ──────────────────────────────────────────────────
            // SectorRenderView reads the live active index from Environment,
            // which SpinObserver.body injects without any @State write.
            ForEach(Array(categories.enumerated()), id: \.element.id) { idx, category in
                SectorRenderView(
                    idx: idx,
                    category: category,
                    size: size,
                    sweep: sweep,
                    activeScale: activeScale
                )
            }

            // ── Labels (counter-rotated to stay screen-upright) ───────────
            ForEach(Array(categories.enumerated()), id: \.element.id) { idx, category in
                let mid = Double(idx) * sweep + sweep / 2
                CategoryLabel(category: category, width: labelWidth)
                    // Cancel the parent ZStack's rotation so text is always readable.
                    .rotationEffect(.degrees(-rotation))
                    .position(point(atMyAngle: mid, radius: size * 0.33, size: size))
            }
        }
        .frame(width: size, height: size)
        // Clip sectors to circle before adding outer rings.
        .clipShape(Circle())
        // Layered outer rings for depth.
        .overlay(
            ZStack {
                // Wider dim ring (outermost).
                Circle().stroke(AppTheme.wheelOuterRingDim, lineWidth: 12)
                    .padding(-4)
                // Thin bright ring right at the wheel edge.
                Circle().stroke(AppTheme.wheelOuterRingBright, lineWidth: 3)
            }
        )
        .shadow(color: .black.opacity(0.50), radius: 22, y: 10)
        // Central hub – sits on top of the clipped wheel.
        .overlay(
            ZStack {
                Circle()
                    .fill(AppTheme.backgroundBottom)
                    .shadow(color: .black.opacity(0.55), radius: 6, y: 2)
                // Inner highlight spot.
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [AppTheme.hubHighlight, .clear],
                            center: UnitPoint(x: 0.38, y: 0.34),
                            startRadius: 0,
                            endRadius: size * 0.09
                        )
                    )
                // Outer border.
                Circle()
                    .stroke(AppTheme.wheelOuterRingBright, lineWidth: 2.5)
            }
            .frame(width: size * 0.17, height: size * 0.17)
        )
    }

    // MARK: - Pointer

    private func pointer(size: CGFloat) -> some View {
        // Downward-pointing arrow that sits just above the wheel edge.
        Triangle()
            .fill(AppTheme.pointer)
            .overlay(Triangle().stroke(Color.black.opacity(0.20), lineWidth: 1.5))
            .frame(width: size * 0.068, height: size * 0.075)
            .shadow(color: .black.opacity(0.45), radius: 5, y: 2)
            .offset(y: -(size / 2) + size * 0.016)
            .accessibilityHidden(true)
    }

    // MARK: - Geometry helpers

    private func myAngle(_ degrees: Double) -> Angle { .degrees(degrees - 90) }

    private func point(atMyAngle mid: Double, radius: CGFloat, size: CGFloat) -> CGPoint {
        let rad = (mid - 90) * .pi / 180
        return CGPoint(x: size / 2 + radius * cos(rad),
                       y: size / 2 + radius * sin(rad))
    }

    private func index(forRotation rot: Double) -> Int {
        let top = ((-rot).truncatingRemainder(dividingBy: 360) + 360)
            .truncatingRemainder(dividingBy: 360)
        return Int(top / sweep) % count
    }

    private func index(atTouch location: CGPoint, size: CGFloat) -> Int {
        let center = CGPoint(x: size / 2, y: size / 2)
        let screenAngle = atan2(location.y - center.y,
                                location.x - center.x) * 180 / .pi
        let myA  = screenAngle + 90 - rotation
        let norm = (myA.truncatingRemainder(dividingBy: 360) + 360)
            .truncatingRemainder(dividingBy: 360)
        return Int(norm / sweep) % count
    }

    // MARK: - Gesture

    private func dragGesture(size: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard !isSpinning else { return }
                let center = CGPoint(x: size / 2, y: size / 2)
                let angle  = atan2(value.location.y - center.y,
                                   value.location.x - center.x) * 180 / .pi

                if lastAngle == nil {
                    startLocation = value.startLocation
                    didMove       = false
                    lastMoveTime  = Date()
                } else if let last = lastAngle {
                    var delta = angle - last
                    if delta >  180 { delta -= 360 }
                    if delta < -180 { delta += 360 }
                    rotation += delta

                    let now = Date()
                    let dt  = now.timeIntervalSince(lastMoveTime)
                    if dt > 0 { velocity = delta / dt }
                    lastMoveTime = now

                    let newIndex = index(forRotation: rotation)
                    if newIndex != hapticTracker.lastSector {
                        hapticTracker.lastSector = newIndex
                        HapticsManager.shared.sectorChanged()
                    }
                }

                let dx = value.location.x - startLocation.x
                let dy = value.location.y - startLocation.y
                if dx * dx + dy * dy > 100 { didMove = true }
                lastAngle = angle
            }
            .onEnded { value in
                defer { lastAngle = nil; didMove = false }
                guard !isSpinning else { return }

                if !didMove {
                    // Direct tap on a sector.
                    HapticsManager.shared.tapSelection()
                    pendingKind = .tap
                    animateSelection(to: index(atTouch: value.location, size: size))
                } else if abs(velocity) > 320 {
                    pendingKind = .flick
                    flick(direction: velocity > 0 ? 1 : -1)
                } else {
                    pendingKind = .snap
                    animateSelection(to: index(forRotation: rotation), duration: 0.45)
                }
            }
    }

    // MARK: - Animations

    private func animateSelection(to idx: Int, duration: Double = 0.5) {
        isSpinning = true
        hapticTracker.lastSector = -1
        let target = rotation + shortestDelta(to: idx)
        if reduceMotion {
            rotation = target
            finalize(index: idx)
        } else {
            withAnimation(.spring(response: duration, dampingFraction: 0.82)) {
                rotation = target
            } completion: {
                finalize(index: idx)
            }
        }
    }

    private func flick(direction: Double) {
        isSpinning = true
        hapticTracker.lastSector = -1
        let turns       = Double(Int.random(in: 3...5))
        let randomIndex = Int.random(in: 0..<count)

        let targetBase = -(Double(randomIndex) * sweep + sweep / 2)
        var target     = rotation + turns * 360 * direction
        let currentMod = target.truncatingRemainder(dividingBy: 360)
        var diff       = targetBase - currentMod
        if direction > 0 && diff < 0 { diff += 360 }
        if direction < 0 && diff > 0 { diff -= 360 }
        target += diff

        if reduceMotion {
            rotation = target
            finalize(index: randomIndex)
        } else {
            withAnimation(.easeOut(duration: 2.8)) {
                rotation = target
            } completion: {
                finalize(index: randomIndex)
            }
        }
    }

    private func shortestDelta(to idx: Int) -> Double {
        let targetBase = -(Double(idx) * sweep + sweep / 2)
        let currentMod = rotation.truncatingRemainder(dividingBy: 360)
        var diff = targetBase - currentMod
        if diff >  180 { diff -= 360 }
        if diff < -180 { diff += 360 }
        return diff
    }

    private func finalize(index idx: Int) {
        // Guard against duplicate completions (e.g. animation callbacks).
        guard isSpinning else { return }
        isSpinning               = false
        hapticTracker.lastSector = idx  // sync so subsequent drag deduplicates correctly

        switch pendingKind {
        case .flick:         HapticsManager.shared.flickLanding()
        case .tap, .snap:    HapticsManager.shared.snapLanding()
        }

        // Settle pulse on the active sector.
        withAnimation(.spring(response: 0.22, dampingFraction: 0.44)) {
            activeScale = 1.07
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.68).delay(0.13)) {
            activeScale = 1.0
        }

        onSelect(categories[idx])
    }
}

// MARK: - Category label

private struct CategoryLabel: View {
    let category: TriviaCategory
    let width: CGFloat

    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: category.iconName)
                .font(.system(size: 17, weight: .semibold))
            Text(category.displayName)
                .font(.system(size: 11, weight: .semibold))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.65)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: width)
        .foregroundStyle(AppTheme.primaryText)
        .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
    }
}

// MARK: - Shapes

/// Pie wedge from the center of the bounding rect.
private struct SectorShape: Shape {
    let startAngle: Angle
    let endAngle: Angle

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        path.move(to: center)
        path.addArc(center: center, radius: radius,
                    startAngle: startAngle, endAngle: endAngle,
                    clockwise: false)
        path.closeSubpath()
        return path
    }
}

/// Downward-pointing triangle used for the fixed top pointer.
private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Haptic tracker

/// Reference type used to deduplicate sector-crossing haptics across
/// animation frames. Mutations to its properties are invisible to SwiftUI's
/// observation system and never trigger a view update.
private final class HapticTracker {
    /// Index of the last sector that generated a haptic (-1 = none yet).
    var lastSector: Int = -1
}

// MARK: - Live active-index environment key

private struct WheelLiveIndexKey: EnvironmentKey {
    static let defaultValue: Int = 0
}

extension EnvironmentValues {
    fileprivate var wheelLiveIndex: Int {
        get { self[WheelLiveIndexKey.self] }
        set { self[WheelLiveIndexKey.self] = newValue }
    }
}

// MARK: - Sector render view

/// Renders one pie wedge. Reads the live active index from the Environment
/// value injected by SpinObserver so that highlighting always reflects the
/// current interpolated rotation — no @State mutation required.
private struct SectorRenderView: View {

    @Environment(\.wheelLiveIndex) private var liveIndex

    let idx:         Int
    let category:    TriviaCategory
    let size:        CGFloat
    let sweep:       Double
    let activeScale: CGFloat

    private var isActive: Bool { idx == liveIndex }

    private func myAngle(_ degrees: Double) -> Angle { .degrees(degrees - 90) }

    var body: some View {
        let startA = myAngle(Double(idx) * sweep)
        let endA   = myAngle(Double(idx) * sweep + sweep)

        ZStack {
            // Base color fill.
            SectorShape(startAngle: startA, endAngle: endA)
                .fill(category.color)

            // Radial highlight – subtle lighter area toward the center.
            SectorShape(startAngle: startA, endAngle: endA)
                .fill(
                    RadialGradient(
                        colors: [AppTheme.sectorHighlight, .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.48
                    )
                )

            // Sector border; glowing stroke on the active wedge.
            SectorShape(startAngle: startA, endAngle: endA)
                .stroke(
                    isActive ? AppTheme.activeSectorBorder : AppTheme.sectorBorder,
                    lineWidth: isActive ? 2.5 : 1.0
                )
                .shadow(
                    color: isActive ? category.color.opacity(0.55) : .clear,
                    radius: 10
                )
        }
        .brightness(isActive ?  0.10 : -0.12)
        .opacity(isActive     ?  1.00 :  0.80)
        .scaleEffect(isActive ? activeScale : 0.97)
        .animation(.easeInOut(duration: 0.18), value: isActive)
        .contentShape(SectorShape(startAngle: startA, endAngle: endA))
        .accessibilityElement()
        .accessibilityLabel(category.displayName)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - Spin observer

/// Visually transparent modifier whose `animatableData` mirrors the wheel's
/// `rotation` state. SwiftUI interpolates `animatableData` frame-by-frame
/// during an animation, so the setter receives the live (presentation)
/// rotation — not just the final value.
///
/// Two responsibilities:
///   1. body(content:) – computes the live active sector from `rotation` and
///      injects it as an Environment value consumed by SectorRenderView.
///      This is pure computation inside `body`; no @State is written.
///   2. animatableData setter – detects sector crossings during automatic
///      spins and defers haptic feedback to after the render pass via
///      DispatchQueue.main.async. Cross-frame deduplication is handled by
///      HapticTracker (a reference type), not by @State, so no SwiftUI
///      "modifying state during view update" warning is triggered.
private struct SpinObserver: ViewModifier, Animatable {

    /// Mirrors the wheel's `rotation` state; SwiftUI animates this
    /// property using the same curve applied to `rotation`.
    var rotation: Double

    /// When false (manual drag or idle) the setter is a no-op.
    let isSpinning: Bool

    let count:        Int
    let sweep:        Double
    let hapticTracker: HapticTracker

    var animatableData: Double {
        get { rotation }
        set {
            rotation = newValue
            guard isSpinning else { return }

            let top = ((-rotation).truncatingRemainder(dividingBy: 360) + 360)
                .truncatingRemainder(dividingBy: 360)
            let newIdx = Int(top / sweep) % max(count, 1)

            guard newIdx != hapticTracker.lastSector else { return }
            // Reference-type mutation: invisible to SwiftUI, no warning.
            hapticTracker.lastSector = newIdx
            // Haptic deferred to after the current render pass.
            DispatchQueue.main.async {
                HapticsManager.shared.sectorChanged()
            }
        }
    }

    func body(content: Content) -> some View {
        // Derive the live active index from the interpolated rotation and
        // push it down the tree via Environment. SectorRenderView reads it.
        // No @State or @Binding is written here.
        let top = ((-rotation).truncatingRemainder(dividingBy: 360) + 360)
            .truncatingRemainder(dividingBy: 360)
        let liveIdx = Int(top / sweep) % max(count, 1)
        return content.environment(\.wheelLiveIndex, liveIdx)
    }
}
