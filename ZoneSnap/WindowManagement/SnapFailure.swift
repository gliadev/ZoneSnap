//
//  SnapFailure.swift
//  ZoneSnap
//
//  WindowManagement — motivos por los que no se pudo colocar una ventana.
//

import Foundation

/// Fallo al colocar una ventana, con el texto que se muestra a la persona.
enum SnapFailure: Equatable, Sendable {
    case accessibilityDenied
    case noTargetWindow
    case monitorNotFound
    case noZones
    case zoneNotFound(Int)
    case moveRejected
    /// La app movió la ventana pero no aceptó el tamaño o la posición pedidos.
    case sizeRejected

    var message: String {
        switch self {
        case .accessibilityDenied:
            "Falta el permiso de Accesibilidad. Actívalo en Ajustes y vuelve a intentarlo."
        case .noTargetWindow:
            "No hay ninguna ventana que mover. Haz clic en una y vuelve a intentarlo."
        case .monitorNotFound:
            "No encuentro ese monitor en pantalla."
        case .noZones:
            "Este monitor no tiene zonas. Créalas en el editor."
        case let .zoneNotFound(number):
            "No existe la zona \(number) en este monitor."
        case .moveRejected:
            "Esta app no permite mover su ventana."
        case .sizeRejected:
            "Esta app no permite ese tamaño de ventana."
        }
    }
}
