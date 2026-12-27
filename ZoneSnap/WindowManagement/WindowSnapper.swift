//
//  WindowSnapper.swift
//  ZoneSnap
//
//  WindowManagement — orquesta el movimiento de la ventana activa a una zona.
//

import AppKit
import CoreGraphics
import Observation

/// Coordina el "snap" de la ventana de la última app activa (distinta de
/// ZoneSnap) a un rectángulo de zona. Reúne permiso, app objetivo, origen del
/// monitor y el `WindowMoving`. Es glue de sistema (NSWorkspace/NSScreen);
/// verificación manual.
@MainActor
@Observable
final class WindowSnapper {
    private let mover: any WindowMoving
    private let authorizer: any AccessibilityAuthorizing
    private let desktop: any DesktopInspecting

    /// Se llama con cada fallo, para avisar aunque el editor esté cerrado.
    var onFailure: ((SnapFailure) -> Void)?

    /// Margen (puntos) para dar por buena la posición final: hay apps que ajustan
    /// el tamaño a su rejilla de caracteres.
    private static let tolerance: CGFloat = 20

    /// PID de la última app activa distinta de ZoneSnap (la que se moverá).
    private(set) var lastActiveOtherPID: pid_t?

    /// Mensaje de estado del último intento, para mostrar en la UI.
    private(set) var statusMessage: String?

    init(
        mover: any WindowMoving,
        authorizer: any AccessibilityAuthorizing,
        desktop: any DesktopInspecting
    ) {
        self.mover = mover
        self.authorizer = authorizer
        self.desktop = desktop
    }

    /// Observa los cambios de app activa para recordar la última que no es
    /// ZoneSnap (a la que se aplicará el movimiento).
    func startObservingActiveApp() {
        let center = NSWorkspace.shared.notificationCenter
        Task { [weak self] in
            for await note in center.notifications(named: NSWorkspace.didActivateApplicationNotification) {
                guard
                    let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                    app.bundleIdentifier != Bundle.main.bundleIdentifier
                else { continue }
                self?.lastActiveOtherPID = app.processIdentifier
            }
        }
    }

    /// App cuya ventana hay que mover: la que está delante o, si es ZoneSnap,
    /// la última activa. Consultar la app frontal cubre el caso de que no haya
    /// habido ningún cambio de app desde que arrancamos.
    var targetPID: pid_t? {
        desktop.frontmostOtherPID ?? lastActiveOtherPID
    }

    func geometry(for monitor: Monitor) -> ScreenGeometry? {
        desktop.geometry(for: monitor.id)
    }

    /// Zonas guardadas ajustadas al área utilizable de la pantalla del monitor,
    /// en coordenadas locales. Es lo que se dibuja y a donde se mueve.
    func usableZones(_ zones: [Zone], savedOn reference: CGSize, for monitor: Monitor) -> [Zone] {
        guard let screen = geometry(for: monitor) else { return zones }
        return ZoneFrameFitter.fit(zones, from: reference, into: screen.usableLocalRect)
    }

    /// Mueve la ventana activa a un rect diseñado sobre el monitor completo.
    func snap(designRect: CGRect, on monitor: Monitor) {
        guard let screen = geometry(for: monitor) else {
            report(.monitorNotFound)
            return
        }
        let rect = ZoneFrameFitter.fit(designRect, from: monitor.resolution, into: screen.usableLocalRect)
        snap(usableRect: rect, on: monitor)
    }

    /// Mueve la ventana a un rect local ya ajustado al área utilizable.
    /// Pide el permiso de Accesibilidad si falta.
    func snap(usableRect: CGRect, on monitor: Monitor, pid: pid_t? = nil) {
        guard authorizer.isTrusted else {
            requestAccessibilityAccess()
            report(.accessibilityDenied)
            return
        }
        guard let pid = pid ?? targetPID else {
            report(.noTargetWindow)
            return
        }
        guard let screen = geometry(for: monitor) else {
            report(.monitorNotFound)
            return
        }

        let frame = WindowFrameCalculator.globalFrame(localRect: usableRect, monitorOrigin: screen.globalOrigin)
        do {
            try mover.moveFocusedWindow(ofPID: pid, to: frame)
        } catch WindowMoverError.noFocusedWindow {
            report(.noTargetWindow)
            return
        } catch {
            report(.moveRejected)
            return
        }

        if let result = try? mover.focusedWindowFrame(ofPID: pid), !Self.matches(result, frame) {
            report(.sizeRejected)
            return
        }
        statusMessage = "Ventana movida ✓"
    }

    func report(_ failure: SnapFailure) {
        statusMessage = failure.message
        onFailure?(failure)
    }

    func requestAccessibilityAccess() {
        authorizer.requestOrOpenSettings()
    }

    private static func matches(_ result: CGRect, _ requested: CGRect) -> Bool {
        abs(result.minX - requested.minX) <= tolerance
            && abs(result.minY - requested.minY) <= tolerance
            && abs(result.width - requested.width) <= tolerance
            && abs(result.height - requested.height) <= tolerance
    }
}
