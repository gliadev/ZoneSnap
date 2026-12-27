//
//  DesktopInspecting.swift
//  ZoneSnap
//
//  WindowManagement — puerto del estado del escritorio (pantallas y app activa).
//

import CoreGraphics
import Foundation

/// Geometría de una pantalla necesaria para colocar ventanas.
struct ScreenGeometry: Equatable, Sendable {
    /// Origen top-left en coordenadas globales (las de Accessibility).
    let globalOrigin: CGPoint
    /// Área sin barra de menús ni Dock, en coordenadas locales top-left.
    let usableLocalRect: CGRect
}

/// Puerto: lo que `WindowSnapper` necesita saber del sistema. Permite probar la
/// lógica de colocación sin pantallas ni apps reales.
@MainActor
protocol DesktopInspecting {
    /// Geometría de la pantalla del monitor, o `nil` si no está conectada.
    func geometry(for monitorID: Monitor.ID) -> ScreenGeometry?

    /// PID de la app en primer plano, o `nil` si es la propia ZoneSnap.
    var frontmostOtherPID: pid_t? { get }
}
