//
//  DragOverlayController.swift
//  ZoneSnap
//
//  WindowManagement — overlay de zonas durante el arrastre de ventanas (F4).
//

import AppKit
import CoreGraphics
import SwiftUI

/// Muestra el overlay de zonas mientras se arrastra una ventana manteniendo
/// **⇧⌃ (Shift+Control)** o **⇧⌥ (Shift+Option)**, y al soltar acopla la ventana a la(s) zona(s)
/// resaltada(s) — sobre una línea divisoria se acopla al span de ambas.
///
/// Glue de sistema (monitores globales de `NSEvent` + `NSWindow` overlay +
/// `AXUIElement`); no es unit-testable. El cálculo de zona/frame se delega en
/// piezas puras testeadas (`OverlayModel`, `WindowFrameCalculator`).
@MainActor
final class DragOverlayController {
    private let app: AppModel
    private let snapper: WindowSnapper
    private let overlayModel = OverlayModel()

    private var overlayWindow: NSWindow?
    private var monitors: [Any] = []
    private var draggedPID: pid_t?
    private var activeScreen: NSScreen?
    private var isStarted = false

    init(app: AppModel, snapper: WindowSnapper) {
        self.app = app
        self.snapper = snapper
    }

    /// Instala los monitores globales de ratón (idempotente).
    func start() {
        guard !isStarted else { return }
        isStarted = true

        let dragged = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged]) { [weak self] _ in
            MainActor.assumeIsolated { self?.handleDrag() }
        }
        let up = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] _ in
            MainActor.assumeIsolated { self?.handleDrop() }
        }
        monitors = [dragged, up].compactMap { $0 }
    }

    private var triggerActive: Bool {
        let flags = NSEvent.modifierFlags
        return flags.contains([.shift, .control]) || flags.contains([.shift, .option])
    }

    private func handleDrag() {
        guard triggerActive else { hideOverlay(); return }

        let mouse = NSEvent.mouseLocation
        guard
            let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }),
            let monitorID = screen.stableMonitorID,
            let monitor = app.monitors.first(where: { $0.id == monitorID })
        else { hideOverlay(); return }

        let saved = app.savedZones(for: monitorID)
        guard !saved.isEmpty else { hideOverlay(); return }
        let reference = app.savedLayoutSize(for: monitorID) ?? monitor.resolution
        let zones = snapper.usableZones(saved, savedOn: reference, for: monitor)

        if draggedPID == nil {
            draggedPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        }

        showOverlay(on: screen, zones: zones)
        overlayModel.highlightZones(at: Self.localPoint(of: mouse, in: screen))
    }

    private func handleDrop() {
        defer {
            draggedPID = nil
            hideOverlay()
        }
        guard
            let pid = draggedPID,
            let screen = activeScreen,
            let monitor = app.monitors.first(where: { $0.id == screen.stableMonitorID }),
            let rect = overlayModel.highlightedRect
        else { return }

        // El window server aún está cerrando su propio arrastre al soltar; si
        // movemos en el mismo instante puede pisar la posición que fijamos.
        Task { [snapper] in
            try? await Task.sleep(for: .milliseconds(80))
            snapper.snap(usableRect: rect, on: monitor, pid: pid)
        }
    }

    // MARK: - Ventana overlay

    private func showOverlay(on screen: NSScreen, zones: [Zone]) {
        overlayModel.configure(bounds: CGRect(origin: .zero, size: screen.frame.size), zones: zones)
        activeScreen = screen

        let window = overlayWindow ?? makeOverlayWindow()
        overlayWindow = window
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
    }

    private func makeOverlayWindow() -> NSWindow {
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .floating
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        window.contentView = NSHostingView(rootView: ZoneOverlayView(model: overlayModel))
        return window
    }

    private func hideOverlay() {
        overlayWindow?.orderOut(nil)
        activeScreen = nil
        overlayModel.highlightedZoneIDs = []
    }

    // MARK: - Geometría

    /// Ratón global (AppKit bottom-left) → punto local del monitor (top-left).
    private static func localPoint(of mouse: CGPoint, in screen: NSScreen) -> CGPoint {
        CGPoint(x: mouse.x - screen.frame.minX, y: screen.frame.maxY - mouse.y)
    }
}
