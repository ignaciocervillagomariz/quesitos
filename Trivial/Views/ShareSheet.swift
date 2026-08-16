//
//  ShareSheet.swift
//  Trivial
//
//  Utility for presenting UIActivityViewController from a SwiftUI context.
//  Finds the topmost UIViewController in the active window scene and presents
//  the activity controller from there, bypassing SwiftUI's sheet system so
//  UIActivityViewController always receives a real presentation context.
//

import UIKit

enum ShareSheetPresenter {

    /// Writes `data` to a uniquely-named temp file, presents UIActivityViewController
    /// from the top-most view controller, and cleans up the file on completion.
    /// Returns false if no active window/root VC is found.
    @discardableResult
    static func present(data: Data, filename: String) -> Bool {
        guard let topVC = topViewController() else { return false }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
            let fileURL = tempDir.appendingPathComponent(filename)
            try data.write(to: fileURL)

            let ac = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
            ac.completionWithItemsHandler = { _, _, _, _ in
                try? FileManager.default.removeItem(at: tempDir)
            }
            topVC.present(ac, animated: true)
            return true
        } catch {
            try? FileManager.default.removeItem(at: tempDir)
            return false
        }
    }

    // MARK: - Private

    private static func topViewController() -> UIViewController? {
        guard
            let windowScene = UIApplication.shared.connectedScenes
                .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
            let root = windowScene.keyWindow?.rootViewController
        else { return nil }

        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}
