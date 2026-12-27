//
//  PermissionModel.swift
//  ZoneSnap
//
//  UI — estado del permiso de Accesibilidad.
//

import Observation

/// Refleja el permiso de Accesibilidad para la barra de menús. El sistema no
/// avisa cuando cambia, así que alguien debe llamar a `refresh()`.
@MainActor
@Observable
final class PermissionModel {
    private let authorizer: any AccessibilityAuthorizing
    private(set) var isTrusted: Bool

    init(authorizer: any AccessibilityAuthorizing) {
        self.authorizer = authorizer
        isTrusted = authorizer.isTrusted
    }

    func refresh() {
        let current = authorizer.isTrusted
        if current != isTrusted { isTrusted = current }
    }

    func requestAccess() {
        authorizer.requestOrOpenSettings()
        refresh()
    }
}
