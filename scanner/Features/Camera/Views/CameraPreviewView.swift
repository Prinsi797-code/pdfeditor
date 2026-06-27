//
//  CameraPreviewView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import AVFoundation
import Combine

struct CameraPreviewView: UIViewRepresentable {

    // MARK: - Properties
    @ObservedObject var camera: CameraModel

    // MARK: - UIViewRepresentable

    func makeUIView(context: Context) -> PreviewUIView {
        let view           = PreviewUIView()
        view.backgroundColor = .black

        let layer            = AVCaptureVideoPreviewLayer(session: camera.session)
        layer.videoGravity   = .resizeAspectFill
        view.previewLayer    = layer
        view.layer.addSublayer(layer)
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        DispatchQueue.main.async {
            uiView.previewLayer?.frame = uiView.bounds
        }
    }

    // MARK: - PreviewUIView

    final class PreviewUIView: UIView {
        var previewLayer: AVCaptureVideoPreviewLayer?

        override func layoutSubviews() {
            super.layoutSubviews()
            previewLayer?.frame = bounds
        }
    }
}
