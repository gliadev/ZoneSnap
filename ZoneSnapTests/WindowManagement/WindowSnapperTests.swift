//
//  WindowSnapperTests.swift
//  ZoneSnapTests
//
//  WindowManagement — tests de la colocación de ventanas y sus fallos.
//

import ApplicationServices
import CoreGraphics
import Testing
import os
@testable import ZoneSnap

@Suite("WindowSnapper")
@MainActor
struct WindowSnapperTests {
    private let monitor = Monitor(name: "Externo", resolution: CGSize(width: 1000, height: 800))
    private let mover = FakeWindowMover()
    private let desktop = FakeDesktop()

    /// Segundo monitor a la derecha, con barra de menús (30) y Dock (70).
    private func makeSnapper(
        authorizer: FakeAuthorizer = FakeAuthorizer(),
        onFailure: @escaping (SnapFailure) -> Void = { _ in }
    ) -> WindowSnapper {
        desktop.screens[monitor.id] = ScreenGeometry(
            globalOrigin: CGPoint(x: 1920, y: 0),
            usableLocalRect: CGRect(x: 0, y: 30, width: 1000, height: 700)
        )
        let snapper = WindowSnapper(mover: mover, authorizer: authorizer, desktop: desktop)
        snapper.onFailure = onFailure
        return snapper
    }

    @Test("una zona de la mitad inferior acaba sobre el Dock y en su monitor")
    func fitsUsableAreaOfMonitor() {
        var failures: [SnapFailure] = []
        let snapper = makeSnapper { failures.append($0) }

        snapper.snap(designRect: CGRect(x: 0, y: 400, width: 1000, height: 400), on: monitor)

        #expect(mover.moves == [CGRect(x: 1920, y: 380, width: 1000, height: 350)])
        #expect(mover.movedPIDs == [42])
        #expect(failures.isEmpty)
    }

    @Test("sin permiso no mueve: lo pide, abre Ajustes y avisa")
    func deniedPermission() {
        let authorizer = FakeAuthorizer(isTrusted: false)
        var failures: [SnapFailure] = []
        let snapper = makeSnapper(authorizer: authorizer) { failures.append($0) }

        snapper.snap(designRect: CGRect(x: 0, y: 0, width: 500, height: 800), on: monitor)

        #expect(mover.moves.isEmpty)
        #expect(authorizer.requests == 1)
        #expect(authorizer.settingsOpened == 1)
        #expect(failures == [.accessibilityDenied])
    }

    @Test("con el permiso ya concedido, el botón abre Ajustes sin volver a pedirlo")
    func buttonWithPermissionOpensSettings() {
        let authorizer = FakeAuthorizer()
        makeSnapper(authorizer: authorizer).requestAccessibilityAccess()

        #expect(authorizer.requests == 0)
        #expect(authorizer.settingsOpened == 1)
    }

    @Test("sin ninguna app a la que mover avisa")
    func noTarget() {
        desktop.frontmostOtherPID = nil
        var failures: [SnapFailure] = []
        let snapper = makeSnapper { failures.append($0) }

        snapper.snap(designRect: CGRect(x: 0, y: 0, width: 500, height: 800), on: monitor)

        #expect(mover.moves.isEmpty)
        #expect(failures == [.noTargetWindow])
    }

    @Test("un monitor desconectado avisa")
    func disconnectedMonitor() {
        var failures: [SnapFailure] = []
        let snapper = makeSnapper { failures.append($0) }
        desktop.screens = [:]

        snapper.snap(designRect: CGRect(x: 0, y: 0, width: 500, height: 800), on: monitor)

        #expect(failures == [.monitorNotFound])
    }

    @Test("si la app rechaza el movimiento avisa", arguments: [
        (WindowMoverError.noFocusedWindow, SnapFailure.noTargetWindow),
        (WindowMoverError.axFailure(.cannotComplete), SnapFailure.moveRejected)
    ])
    func moveError(error: WindowMoverError, expected: SnapFailure) {
        mover.state.withLock { $0.moveError = error }
        var failures: [SnapFailure] = []
        let snapper = makeSnapper { failures.append($0) }

        snapper.snap(designRect: CGRect(x: 0, y: 0, width: 500, height: 800), on: monitor)

        #expect(failures == [expected])
        #expect(snapper.statusMessage == expected.message)
    }

    @Test("si la ventana no cabe en la zona por su tamaño mínimo avisa")
    func minimumSize() {
        mover.state.withLock { $0.minimumSize = CGSize(width: 800, height: 100) }
        var failures: [SnapFailure] = []
        let snapper = makeSnapper { failures.append($0) }

        snapper.snap(designRect: CGRect(x: 0, y: 0, width: 500, height: 800), on: monitor)

        #expect(failures == [.sizeRejected])
    }
}

@Suite("PermissionModel")
@MainActor
struct PermissionModelTests {
    @Test("refresh refleja que se ha concedido el permiso")
    func refreshSeesGrant() {
        let authorizer = FakeAuthorizer(isTrusted: false)
        let model = PermissionModel(authorizer: authorizer)
        #expect(!model.isTrusted)

        authorizer.state.withLock { $0.isTrusted = true }
        model.refresh()

        #expect(model.isTrusted)
    }
}
