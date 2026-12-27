//
//  ZoneSnapApp.swift
//  ZoneSnap
//
//  Punto de entrada de la app: ventana del editor + menú de barra de estado.
//

import AppKit
import SwiftUI

/// Delegate de la app: crea los servicios y los arranca al lanzar (no al abrir el
/// editor), de modo que los atajos y el drag funcionen aunque el editor esté
/// cerrado. Además fija la app como accesoria (sin icono en el Dock).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let app: AppModel
    let snapper: WindowSnapper
    let dragOverlay: DragOverlayController
    let shortcuts: KeyboardShortcutController
    let launchAtLogin: LaunchAtLoginModel
    let permission: PermissionModel
    private let failureHUD = FailureHUDController()

    override init() {
        let appModel = AppModel(
            repository: LocalZoneConfigRepository(),
            monitorProvider: NSScreenMonitorProvider()
        )
        let mover = AXWindowMover()
        let authorizer = SystemAccessibilityAuthorizer()
        let windowSnapper = WindowSnapper(
            mover: mover,
            authorizer: authorizer,
            desktop: SystemDesktopInspector()
        )
        permission = PermissionModel(authorizer: authorizer)
        app = appModel
        snapper = windowSnapper
        dragOverlay = DragOverlayController(app: appModel, snapper: windowSnapper)
        shortcuts = KeyboardShortcutController(app: appModel, snapper: windowSnapper, mover: mover)
        launchAtLogin = LaunchAtLoginModel(manager: SystemLoginItemManager())
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
        snapper.onFailure = { [failureHUD] failure in failureHUD.show(failure.message) }
        snapper.startObservingActiveApp()
        dragOverlay.start()
        shortcuts.start()
        Task { await app.start() }
        observeScreenChanges()
        watchPermission()
    }

    /// macOS no avisa al conceder o revocar el permiso: se consulta cada poco.
    private func watchPermission() {
        Task { [permission] in
            while !Task.isCancelled {
                permission.refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    /// Vuelve a leer los monitores al conectar, desconectar o cambiar de
    /// resolución; si no, los monitores nuevos no tienen zonas hasta reiniciar.
    private func observeScreenChanges() {
        Task { [app] in
            let changes = NotificationCenter.default
                .notifications(named: NSApplication.didChangeScreenParametersNotification)
                .map { _ in () }
            for await _ in changes {
                await app.refreshMonitors()
            }
        }
    }
}

@main
struct ZoneSnapApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("ZoneSnap — Editor", id: ZoneSnapWindow.editor) {
            EditorView(
                app: appDelegate.app,
                snapper: appDelegate.snapper,
                dragOverlay: appDelegate.dragOverlay,
                shortcuts: appDelegate.shortcuts
            )
        }
        .windowResizability(.contentMinSize)

        MenuBarExtra {
            MenubarView(launchAtLogin: appDelegate.launchAtLogin, permission: appDelegate.permission)
        } label: {
            MenubarIcon(permission: appDelegate.permission)
        }
    }
}
