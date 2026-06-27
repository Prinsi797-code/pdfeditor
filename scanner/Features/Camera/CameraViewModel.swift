//
//  CameraViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 16/04/26.
//

import SwiftUI
import Combine

// MARK: - Camera ViewModel
final class CameraViewModel: ObservableObject {

    // MARK: Published State
    @Published var selectedMode:    ScanMode    = .document
    @Published var selectedFilter:  FilterType  = .original
    @Published var scannedImages:   [UIImage]   = []
    @Published var flashMode:       FlashMode   = .auto
    @Published var isAutoCapture:   Bool        = false
    @Published var showAutoLabel:   Bool        = false
    @Published var showReviewScreen: Bool       = false
    @Published var showPhotoPicker: Bool        = false

    // MARK: Camera
    let camera = CameraModel()

    // MARK: Private
    private var cancellables    = Set<AnyCancellable>()
    private var autoCaptureTimer: Timer?

    // MARK: Init
    init() {
        observeCapturedImage()
    }

    // MARK: - Observe Camera Output
    private func observeCapturedImage() {
        camera.$capturedImage
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] image in
                guard let self else { return }
                let resized = image.downsampledForEditing()
                self.scannedImages.append(resized)
                self.camera.capturedImage = nil
            }
            .store(in: &cancellables)
    }

    // MARK: - Flash
    func cycleFlash() {
        camera.cycleFlash()
        flashMode = camera.currentFlash
    }

    var flashIconName: String {
        flashMode.icon
    }

    // MARK: - Capture
    func capturePhoto() {
        camera.capturePhoto()
    }

    // MARK: - Auto Capture
    func toggleAutoCapture() {
        isAutoCapture.toggle()

        showAutoLabel = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            self?.showAutoLabel = false
        }

        if isAutoCapture {
            autoCaptureTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
                self?.capturePhoto()
            }
        } else {
            stopAutoCapture()
        }
    }

    private func stopAutoCapture() {
        autoCaptureTimer?.invalidate()
        autoCaptureTimer = nil
    }

    // MARK: - Session Lifecycle
    func startSession() {
        camera.startSession()
    }

    func stopSession() {
        camera.stopSession()
        stopAutoCapture()
    }

    // MARK: - Review
    func openReview() {
        guard !scannedImages.isEmpty else { return }
        showReviewScreen = true
    }

    func retake() {
        scannedImages.removeAll()
        showReviewScreen = false
        camera.startSession()
    }

    // MARK: - Deinit
    deinit {
        stopAutoCapture()
    }
}
