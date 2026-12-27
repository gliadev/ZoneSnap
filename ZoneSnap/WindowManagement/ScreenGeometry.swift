//
//  ScreenGeometry.swift
//  ZoneSnap
//
//  WindowManagement — geometría de `NSScreen` compartida por arrastre y atajos.
//

import AppKit
import CoreGraphics

extension NSScreen {
    /// Identidad estable del display (la misma que usa `Monitor.id`).
    var stableMonitorID: Monitor.ID? {
        guard let displayID = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else {
            return nil
        }
        return NSScreenMonitorProvider.stableUUID(for: displayID)
    }

    /// Origen top-left en coordenadas globales (las de Accessibility).
    var globalTopLeftOrigin: CGPoint {
        let primaryHeight = (NSScreen.screens.first { $0.frame.origin == .zero } ?? self).frame.height
        return CoordinateConverter(primaryHeight: primaryHeight).toTopLeft(frame).origin
    }

    /// Área sin barra de menús ni Dock, en coordenadas locales top-left.
    var usableLocalRect: CGRect {
        CGRect(
            x: visibleFrame.minX - frame.minX,
            y: frame.maxY - visibleFrame.maxY,
            width: visibleFrame.width,
            height: visibleFrame.height
        )
    }
}
