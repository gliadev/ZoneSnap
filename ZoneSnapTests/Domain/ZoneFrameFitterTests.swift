//
//  ZoneFrameFitterTests.swift
//  ZoneSnapTests
//
//  Domain — tests del ajuste de zonas al área utilizable.
//

import CoreGraphics
import Testing
@testable import ZoneSnap

@Suite("ZoneFrameFitter")
struct ZoneFrameFitterTests {
    private let full = CGSize(width: 1920, height: 1080)
    /// Barra de menús de 30 pt arriba y Dock de 70 pt abajo.
    private let usable = CGRect(x: 0, y: 30, width: 1920, height: 980)

    @Test("la pantalla completa se convierte en el área utilizable")
    func fullScreen() {
        let rect = CGRect(origin: .zero, size: full)
        #expect(ZoneFrameFitter.fit(rect, from: full, into: usable) == usable)
    }

    @Test("dos filas contiguas siguen contiguas y dentro del área utilizable")
    func stackedRows() {
        let top = ZoneFrameFitter.fit(CGRect(x: 0, y: 0, width: 1920, height: 540), from: full, into: usable)
        let bottom = ZoneFrameFitter.fit(CGRect(x: 0, y: 540, width: 1920, height: 540), from: full, into: usable)

        #expect(top.minY == usable.minY)
        #expect(top.maxY == bottom.minY)
        #expect(bottom.maxY == usable.maxY)
    }

    @Test("tres columnas con decimales no dejan huecos ni solapes")
    func roundingKeepsColumnsAdjacent() {
        let area = CGRect(x: 0, y: 0, width: 1000, height: 1080)
        let columns = TestZones.grid(CGRect(origin: .zero, size: full), columns: 3, rows: 1)
        let fitted = ZoneFrameFitter.fit(columns, from: full, into: area).map(\.rect)

        #expect(fitted[0].maxX == fitted[1].minX)
        #expect(fitted[1].maxX == fitted[2].minX)
        #expect(fitted[2].maxX == area.maxX)
        #expect(fitted.allSatisfy { $0.width == $0.width.rounded() })
    }

    @Test("un Dock lateral desplaza y estrecha las zonas")
    func sideDock() {
        let area = CGRect(x: 80, y: 0, width: 1840, height: 1080)
        let left = ZoneFrameFitter.fit(CGRect(x: 0, y: 0, width: 960, height: 1080), from: full, into: area)
        #expect(left == CGRect(x: 80, y: 0, width: 920, height: 1080))
    }

    @Test("un cambio de resolución reescala las zonas guardadas")
    func resolutionChange() {
        let area = CGRect(x: 0, y: 0, width: 2560, height: 1440)
        let rect = CGRect(x: 960, y: 0, width: 960, height: 1080)
        #expect(ZoneFrameFitter.fit(rect, from: full, into: area) == CGRect(x: 1280, y: 0, width: 1280, height: 1440))
    }

    @Test("una referencia vacía no altera el rect")
    func emptyReference() {
        let rect = CGRect(x: 10, y: 10, width: 100, height: 100)
        #expect(ZoneFrameFitter.fit(rect, from: .zero, into: usable) == rect)
    }

    @Test("ajustar zonas conserva identidad y nombre")
    func keepsIdentity() {
        let zone = Zone(rect: CGRect(origin: .zero, size: full), name: "Editor")
        let fitted = ZoneFrameFitter.fit([zone], from: full, into: usable)
        #expect(fitted.map(\.id) == [zone.id])
        #expect(fitted.first?.name == "Editor")
    }
}
