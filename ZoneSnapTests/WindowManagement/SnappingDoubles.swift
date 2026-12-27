//
//  SnappingDoubles.swift
//  ZoneSnapTests
//
//  Soporte de tests — dobles de los puertos que tocan el sistema.
//

import CoreGraphics
import Foundation
import os
@testable import ZoneSnap

/// Ventana simulada: guarda lo que le piden y responde con su frame actual.
final class FakeWindowMover: WindowMoving {
    struct State: Sendable {
        var moves: [CGRect] = []
        var movedPIDs: [pid_t] = []
        var frame = CGRect(x: 100, y: 100, width: 400, height: 300)
        var moveError: WindowMoverError?
        /// Si no es `nil`, la app impone este tamaño mínimo.
        var minimumSize: CGSize?
    }

    let state = OSAllocatedUnfairLock(initialState: State())

    var moves: [CGRect] { state.withLock { $0.moves } }
    var movedPIDs: [pid_t] { state.withLock { $0.movedPIDs } }

    func moveFocusedWindow(ofPID pid: pid_t, to frame: CGRect) throws {
        try state.withLock { state in
            if let error = state.moveError { throw error }
            state.moves.append(frame)
            state.movedPIDs.append(pid)
            var result = frame
            if let minimum = state.minimumSize {
                result.size.width = max(result.width, minimum.width)
                result.size.height = max(result.height, minimum.height)
            }
            state.frame = result
        }
    }

    func focusedWindowFrame(ofPID pid: pid_t) throws -> CGRect {
        state.withLock { $0.frame }
    }
}

final class FakeAuthorizer: AccessibilityAuthorizing {
    struct State: Sendable {
        var isTrusted: Bool
        var requests = 0
        var settingsOpened = 0
    }

    let state: OSAllocatedUnfairLock<State>

    init(isTrusted: Bool = true) {
        state = OSAllocatedUnfairLock(initialState: State(isTrusted: isTrusted))
    }

    var isTrusted: Bool { state.withLock { $0.isTrusted } }
    var requests: Int { state.withLock { $0.requests } }
    var settingsOpened: Int { state.withLock { $0.settingsOpened } }

    func requestAccess() -> Bool {
        state.withLock {
            $0.requests += 1
            return $0.isTrusted
        }
    }

    func openSettings() {
        state.withLock { $0.settingsOpened += 1 }
    }
}

final class FakeDesktop: DesktopInspecting {
    var screens: [Monitor.ID: ScreenGeometry] = [:]
    var frontmostOtherPID: pid_t? = 42

    func geometry(for monitorID: Monitor.ID) -> ScreenGeometry? {
        screens[monitorID]
    }
}
