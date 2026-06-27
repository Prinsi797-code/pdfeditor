//
//  CameraView.swift
//  scanner
//
//  Features/Camera/CameraView.swift
//

import SwiftUI
import Combine

struct CameraView: View {

    // MARK: - Environment & ViewModels
    @EnvironmentObject var vm      : DocScannerViewModel
    @EnvironmentObject var settings: SettingsModel
    @Environment(\.dismiss) private var dismiss

    @StateObject private var cameraVM = CameraViewModel()

    // MARK: - Body
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                topToolbar

                if cameraVM.showAutoLabel {
                    autoLabel
                }
                cameraArea
                bottomControls
            }
        }
        .onAppear    { cameraVM.startSession() }
        .onDisappear { cameraVM.stopSession() }
        .sheet(isPresented: $cameraVM.showPhotoPicker) {
            PHPickerRepresentable(selectedImages: $cameraVM.scannedImages)
        }
        .fullScreenCover(isPresented: $cameraVM.showReviewScreen) {
            ReviewScanView(
                images: cameraVM.scannedImages,
                filter: cameraVM.selectedFilter,
                onSave: { folder, name in
//                    vm.addPDFDocument(
//                        to: folder,
//                        images: cameraVM.scannedImages,
//                        name: name,
//                        filter: cameraVM.selectedFilter,
//                        docID: UUID()
//                    )
                    cameraVM.showReviewScreen = false
                    dismiss()
                },
                onRetake: { cameraVM.retake() }
            )
            .environmentObject(vm)
        }
    }

    // MARK: - Camera Area

    private var cameraArea: some View {
        ZStack {
            CameraPreviewView(camera: cameraVM.camera)
                .ignoresSafeArea(edges: .horizontal)

            VStack {
                Spacer()
                HStack {
                    Spacer()
                    viewfinderOverlay
                    Spacer()
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Auto Label

    private var autoLabel: some View {
        Text(cameraVM.isAutoCapture ? "AUTO ON" : "AUTO OFF")
            .font(.system(size: 22, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(cameraVM.isAutoCapture
                          ? Color.blue.opacity(0.8)
                          : Color.black.opacity(0.7))
            )
            .transition(.opacity)
            .zIndex(99)
    }

    // MARK: - Viewfinder Overlay

    private var viewfinderOverlay: some View {
        ZStack {
            GeometryReader { geo in
                let w     = geo.size.width
                let h     = geo.size.height
                let len   : CGFloat = 24
                let thick : CGFloat = 3
                let color           = Color.white

                Group {
                    // Top-left
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: len))
                        p.addLine(to: CGPoint(x: 0, y: 0))
                        p.addLine(to: CGPoint(x: len, y: 0))
                    }.stroke(color, lineWidth: thick)

                    // Top-right
                    Path { p in
                        p.move(to: CGPoint(x: w - len, y: 0))
                        p.addLine(to: CGPoint(x: w, y: 0))
                        p.addLine(to: CGPoint(x: w, y: len))
                    }.stroke(color, lineWidth: thick)

                    // Bottom-left
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: h - len))
                        p.addLine(to: CGPoint(x: 0, y: h))
                        p.addLine(to: CGPoint(x: len, y: h))
                    }.stroke(color, lineWidth: thick)

                    // Bottom-right
                    Path { p in
                        p.move(to: CGPoint(x: w - len, y: h))
                        p.addLine(to: CGPoint(x: w, y: h))
                        p.addLine(to: CGPoint(x: w, y: h - len))
                    }.stroke(color, lineWidth: thick)
                }
            }
        }
        .frame(width: 220, height: 280)
    }

    // MARK: - Top Toolbar

    private var topToolbar: some View {
        HStack(spacing: 0) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .foregroundColor(.white)
                    .font(.system(size: 18, weight: .medium))
                    .padding(12)
            }

            Spacer()

            Button { cameraVM.cycleFlash() } label: {
                Image(systemName: cameraVM.flashIconName)
                    .foregroundColor(.white)
                    .font(.system(size: 18))
                    .padding(12)
            }

            Button { cameraVM.toggleAutoCapture() } label: {
                Image(systemName: "timer")
                    .foregroundColor(cameraVM.isAutoCapture ? .blue : .white)
                    .font(.system(size: 18))
                    .padding(12)
            }
        }
        .background(Color.black)
        .padding(.top, 8)
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        HStack(spacing: 0) {

            // LEFT — Review / image stack
            Button { cameraVM.openReview() } label: {
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.5), lineWidth: 1.5)
                            .frame(width: 60, height: 60)

                        if let lastImg = cameraVM.scannedImages.last {
                            Image(uiImage: lastImg)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 60, height: 60)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            Image(systemName: "photo.stack")
                                .foregroundColor(.white.opacity(0.4))
                                .font(.system(size: 24))
                        }
                    }

                    if !cameraVM.scannedImages.isEmpty {
                        Text("\(cameraVM.scannedImages.count)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                LinearGradient(
                                    colors: [
                                        settings.accentColor.color,
                                        settings.accentColor.color.opacity(0.7)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(Capsule())
                            .offset(x: 8, y: -8)
                    }
                }
            }
            .frame(maxWidth: .infinity)

            // CENTER — Capture button
            Button { cameraVM.capturePhoto() } label: {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 80, height: 80)
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    settings.accentColor.color,
                                    settings.accentColor.color.opacity(0.7)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 70, height: 70)
                    Image(systemName: "camera.fill")
                        .foregroundColor(.white)
                        .font(.system(size: 30))
                }
            }
            .frame(width: 120)

            // RIGHT — Gallery picker
            Button { cameraVM.showPhotoPicker = true } label: {
                Image(systemName: "photo.fill.on.rectangle.fill")
                    .foregroundColor(.white)
                    .font(.system(size: 28))
                    .frame(width: 60, height: 60)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .frame(width: 120)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
        .background(Color.black)
    }
}
