//
//  ZoneFrameFitter.swift
//  ZoneSnap
//
//  Domain — adapta las zonas del monitor completo al área utilizable.
//

import CoreGraphics

/// Las zonas se diseñan y guardan sobre el monitor completo, pero macOS no deja
/// colocar ventanas bajo la barra de menús y el Dock las tapa. Esta lógica pura
/// escala las zonas al área utilizable, conservando las proporciones. También
/// cubre el cambio de resolución entre el guardado y el uso.
enum ZoneFrameFitter {
    /// Proyecta `rect`, expresado sobre un área `reference` con origen (0,0),
    /// dentro de `usable`. Redondea los bordes (no el tamaño) para que las zonas
    /// contiguas no dejen huecos ni se solapen.
    static func fit(_ rect: CGRect, from reference: CGSize, into usable: CGRect) -> CGRect {
        guard reference.width > 0, reference.height > 0 else { return rect }
        let scaleX = usable.width / reference.width
        let scaleY = usable.height / reference.height

        let minX = (usable.minX + rect.minX * scaleX).rounded()
        let minY = (usable.minY + rect.minY * scaleY).rounded()
        let maxX = (usable.minX + rect.maxX * scaleX).rounded()
        let maxY = (usable.minY + rect.maxY * scaleY).rounded()
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// Ajusta una lista de zonas conservando identidad, nombre y orden.
    static func fit(_ zones: [Zone], from reference: CGSize, into usable: CGRect) -> [Zone] {
        zones.map { zone in
            Zone(id: zone.id, rect: fit(zone.rect, from: reference, into: usable), name: zone.name)
        }
    }
}
