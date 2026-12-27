//
//  FailureHUDView.swift
//  ZoneSnap
//
//  UI — contenido del aviso flotante de fallo.
//

import SwiftUI

struct FailureHUDView: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.headline)
            .padding()
            .background(.regularMaterial, in: .rect(cornerRadius: 12))
            .padding()
            .fixedSize()
    }
}

#Preview {
    FailureHUDView(message: SnapFailure.sizeRejected.message)
}
