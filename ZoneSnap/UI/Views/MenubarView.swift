//
//  MenubarView.swift
//  ZoneSnap
//
//  UI — contenido del menú de la barra de estado.
//

import SwiftUI

/// Contenido del `MenuBarExtra`: abrir el editor, arrancar al inicio y salir.
struct MenubarView: View {
    @Environment(\.openWindow) private var openWindow
    @Bindable var launchAtLogin: LaunchAtLoginModel

    let permission: PermissionModel

    var body: some View {
        if permission.isTrusted {
            Label("Accesibilidad: concedida", systemImage: "checkmark.circle")
        } else {
            Label("Accesibilidad: falta el permiso", systemImage: "exclamationmark.triangle")
            Button("Conceder permiso…", systemImage: "lock.open") {
                permission.requestAccess()
            }
        }

        Divider()

        Button("Abrir editor", systemImage: "rectangle.split.2x2") {
            openWindow(id: ZoneSnapWindow.editor)
        }

        Divider()

        Toggle("Arrancar al iniciar sesión", isOn: launchAtLoginBinding)

        Divider()

        Button("Salir de ZoneSnap", systemImage: "power") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin.isEnabled },
            set: { launchAtLogin.setEnabled($0) }
        )
    }
}

/// Icono de la barra de menús: cambia a aviso mientras falte el permiso.
struct MenubarIcon: View {
    let permission: PermissionModel

    var body: some View {
        Image(systemName: permission.isTrusted ? "rectangle.split.2x2" : "exclamationmark.triangle")
            .accessibilityLabel(permission.isTrusted ? "ZoneSnap" : "ZoneSnap: falta el permiso de Accesibilidad")
    }
}

/// Identificadores de las ventanas de la app.
enum ZoneSnapWindow {
    static let editor = "editor"
}
