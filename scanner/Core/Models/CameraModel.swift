//
//  CameraModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import AVFoundation
import UIKit
import Combine

// MARK: - Flash Mode
enum FlashMode {
    case auto, on, off

    var avFlashMode: AVCaptureDevice.FlashMode {
        switch self {
        case .auto: return .auto
        case .on:   return .on
        case .off:  return .off
        }
    }

    /// Cycle to next flash mode
    var next: FlashMode {
        switch self {
        case .auto: return .on
        case .on:   return .off
        case .off:  return .auto
        }
    }

    var icon: String {
        switch self {
        case .auto: return "bolt.badge.automatic"
        case .on:   return "bolt.fill"
        case .off:  return "bolt.slash.fill"
        }
    }
}

// MARK: - Camera Model
final class CameraModel: NSObject, ObservableObject {

    // MARK: Published
    @Published var capturedImage: UIImage? = nil
    @Published var isReady: Bool = false
    @Published var currentFlash: FlashMode = .auto

    // MARK: AVFoundation
    let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.scanner.camera.session", qos: .userInitiated)

    // MARK: Init
    override init() {
        super.init()
        setupSession()
    }

    // MARK: Setup
    func setupSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            guard
                let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                let input  = try? AVCaptureDeviceInput(device: device)
            else {
                self.session.commitConfiguration()
                return
            }

            if self.session.canAddInput(input)        { self.session.addInput(input) }
            if self.session.canAddOutput(self.output) { self.session.addOutput(self.output) }

            self.session.commitConfiguration()

            DispatchQueue.main.async { self.isReady = true }
        }
    }

    // MARK: Session Control
    func startSession() {
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    // MARK: Capture
    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        settings.flashMode = currentFlash.avFlashMode
        output.capturePhoto(with: settings, delegate: self)
    }

    func cycleFlash() {
        currentFlash = currentFlash.next
    }
}

// MARK: - AVCapturePhotoCaptureDelegate
extension CameraModel: AVCapturePhotoCaptureDelegate {
    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard
            error == nil,
            let data = photo.fileDataRepresentation()
        else { return }

        let image = UIImage.downsampledFromData(data, maxDimension: 2048)
                 ?? UIImage(data: data)

        DispatchQueue.main.async { [weak self] in
            self?.capturedImage = image
        }
    }
}
