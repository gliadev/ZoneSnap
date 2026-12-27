//
//  KeyboardShortcutControllerTests.swift
//  ZoneSnapTests
//
//  WindowManagement — tests de lo que hace cada atajo (sin registrar hotkeys).
//

import CoreGraphics
import Testing
import os
@testable import ZoneSnap

@Suite("KeyboardShortcutController")
@MainActor
struct KeyboardShortcutControllerTests {
    private let monitor = Monitor(name: "A", resolution: CGSize(width: 1000, height: 800))
    private let mover = FakeWindowMover()
    private let desktop = FakeDesktop()
    /// Ids de hotkey de las flechas; los dígitos usan su propio número.
    private let rightArrow: UInt32 = 1002

    private final class Failures {
        var all: [SnapFailure] = []
    }

    private func makeController(zones: [Zone]) async -> (KeyboardShortcutController, Failures) {
        desktop.screens[monitor.id] = ScreenGeometry(
            globalOrigin: .zero,
            usableLocalRect: CGRect(x: 0, y: 30, width: 1000, height: 700)
        )
        let app = AppModel(
            repository: InMemoryZoneConfigRepository(),
            monitorProvider: StaticMonitorProvider(monitors: [monitor])
        )
        await app.refreshMonitors()
        if !zones.isEmpty { app.setLayout(zones: zones, for: monitor) }

        let snapper = WindowSnapper(mover: mover, authorizer: FakeAuthorizer(), desktop: desktop)
        let failures = Failures()
        snapper.onFailure = { failures.all.append($0) }
        return (KeyboardShortcutController(app: app, snapper: snapper, mover: mover), failures)
    }

    private var halves: [Zone] {
        TestZones.grid(CGRect(x: 0, y: 0, width: 1000, height: 800), columns: 2, rows: 1)
    }

    @Test("el dígito 2 mueve a la segunda zona dentro del área utilizable")
    func digit() async {
        let (controller, failures) = await makeController(zones: halves)

        controller.handleHotKey(id: 2)

        #expect(mover.moves == [CGRect(x: 500, y: 30, width: 500, height: 700)])
        #expect(failures.all.isEmpty)
    }

    @Test("la flecha derecha avanza desde la zona donde está la ventana")
    func arrow() async {
        let (controller, _) = await makeController(zones: halves)

        controller.handleHotKey(id: 1)
        controller.handleHotKey(id: rightArrow)

        #expect(mover.moves.last == CGRect(x: 500, y: 30, width: 500, height: 700))
    }

    @Test("un número sin zona avisa y no mueve")
    func missingZone() async {
        let (controller, failures) = await makeController(zones: halves)

        controller.handleHotKey(id: 7)

        #expect(mover.moves.isEmpty)
        #expect(failures.all == [.zoneNotFound(7)])
    }

    @Test("un monitor sin zonas avisa")
    func noZones() async {
        let (controller, failures) = await makeController(zones: [])

        controller.handleHotKey(id: 1)

        #expect(failures.all == [.noZones])
    }
}
