//
//  FailureHUDController.swift
//  ZoneSnap
//
//  WindowManagement — aviso flotante cuando no se puede colocar una ventana.
//

import AppKit
import SwiftUI

/// Muestra unos segundos un aviso que no roba el foco, para que el fallo se vea
/// aunque el editor esté cerrado. No necesita permiso de notificaciones.
/// Verificación manual.
@MainActor
final class FailureHUDController {
    private var panel: NSPanel?
    private var dismissal: Task<Void, Never>?

    func show(_ message: String) {
        let panel = panel ?? makePanel()
        self.panel = panel

        let content = NSHostingView(rootView: FailureHUDView(message: message))
        panel.contentView = content
        let size = content.fittingSize

        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        if let visible = screen?.visibleFrame {
            let origin = CGPoint(x: visible.midX - size.width / 2, y: visible.maxY - size.height)
            panel.setFrame(CGRect(origin: origin, size: size), display: true)
        }
        panel.orderFrontRegardless()
        AccessibilityNotification.Announcement(message).post()

        dismissal?.cancel()
        dismissal = Task { [weak panel] in
            try? await Task.sleep(for: .seconds(4))
            if Task.isCancelled { return }
            panel?.orderOut(nil)
        }
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        return panel
    }
}
