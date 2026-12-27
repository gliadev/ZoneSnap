//
//  SystemDesktopInspector.swift
//  ZoneSnap
//
//  WindowManagement — adapter del escritorio sobre NSScreen y NSWorkspace.
//

import AppKit

/// Adapter real de `DesktopInspecting`. Verificación manual.
struct SystemDesktopInspector: DesktopInspecting {
    func geometry(for monitorID: Monitor.ID) -> ScreenGeometry? {
        guard let screen = NSScreen.screens.first(where: { $0.stableMonitorID == monitorID }) else {
            return nil
        }
        return ScreenGeometry(globalOrigin: screen.globalTopLeftOrigin, usableLocalRect: screen.usableLocalRect)
    }

    var frontmostOtherPID: pid_t? {
        let front = NSWorkspace.shared.frontmostApplication
        guard let front, front.bundleIdentifier != Bundle.main.bundleIdentifier else { return nil }
        return front.processIdentifier
    }
}
