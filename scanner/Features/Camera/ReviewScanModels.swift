//
//  ReviewScanModels.swift
//  scanner
//

import SwiftUI
import PencilKit
import Combine

// MARK: - Draw Path
struct DrawPath: Identifiable {
    let id         = UUID()
    var points:    [CGPoint]
    var color:     Color
    var lineWidth: CGFloat
}

// MARK: - Text Overlay
//struct TextOverlay: Identifiable {
//    let id       = UUID()
//    var text:     String
//    var position: CGPoint
//    var color:    Color   = .black
//    var fontSize: CGFloat = 24
//}

struct TextOverlay: Identifiable {
    let id          = UUID()
    var text:       String
    var position:   CGPoint
    var fontSize:   CGFloat = 18
    var color:      Color   = .black
    var fontFamily: String  = "System"
    var capturedFrame: CGRect = .zero
}

// MARK: - PKCanvas Representable
struct PKCanvasRepresentable: UIViewRepresentable {

    @Binding var canvasView: PKCanvasView
    var toolPicker: PKToolPicker

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy   = .anyInput
        canvasView.backgroundColor = .clear
        canvasView.isOpaque        = false

        toolPicker.setVisible(true, forFirstResponder: canvasView)
        toolPicker.addObserver(canvasView)
        DispatchQueue.main.async { canvasView.becomeFirstResponder() }

        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {}
}
