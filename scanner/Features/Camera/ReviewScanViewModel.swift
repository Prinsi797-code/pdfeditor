//
//  ReviewScanViewModel.swift
//  scanner
//

import SwiftUI
import PencilKit
import Combine

// MARK: - Bottom Mode
enum BottomMode {
    case main, edit, color, crop, draw, addText
}

// MARK: - Review Scan ViewModel
final class ReviewScanViewModel: ObservableObject {

    // MARK: Dependencies (injected via configure)
    private weak var docVM:    DocScannerViewModel?
    private weak var settings: SettingsModel?
    private var sourceImages:  [UIImage] = []

    // MARK: Published — Page & Name
    @Published var currentPage:      Int     = 0
    @Published var docName:          String  = "Scan_\(Int(Date().timeIntervalSince1970))"
    @Published var imageAreaOriginY: CGFloat = 0
    @Published var selectedTextSize:   CGFloat = 18
    @Published var selectedTextColor:  Color   = .black
    @Published var selectedFontFamily: String  = "System"


    // MARK: Published — Flow
    @Published var showFolderPicker:  Bool       = false
    @Published var showSecurePrompt:  Bool       = false
    @Published var pendingSaveFolder: DocFolder? = nil
    @Published var isProcessing:      Bool       = false

    // MARK: Published — Images
    @Published var processedImages: [UIImage] = []
    @Published var imageFrame:      CGRect    = .zero

    // MARK: Published — Editing
    @Published var bottomMode: BottomMode = .main
    @Published var filter:     FilterType

    // MARK: Published — Crop
    @Published var cropRect: CGRect = CGRect(x: 0.05, y: 0.05, width: 0.9, height: 0.9)

    // MARK: Published — Text
    @Published var textOverlays:  [TextOverlay] = []
    @Published var showTextInput: Bool          = false
    @Published var pendingText:   String        = ""

    // MARK: PencilKit (UIKit owned here, passed to representable)
    var canvasView   = PKCanvasView()
    var toolPicker   = PKToolPicker()
    var pageDrawings = [Int: PKDrawing]()

    // MARK: Computed
    var accentColor: Color {
        settings?.accentColor.color ?? .blue
    }

    var firstProcessedImage: UIImage? {
        processedImages.first
    }

    // MARK: - Init
    init(filter: FilterType) {
        self.filter = filter
    }

    // MARK: - Configure (call from .onAppear — runs once)
    func configure(vm: DocScannerViewModel, settings: SettingsModel, images: [UIImage]) {
        guard docVM == nil else { return }
        self.docVM    = vm
        self.settings = settings
        sourceImages  = images
        reprocessImages()
    }

    // MARK: - Reprocess
    func reprocessImages() {
        guard let vm = docVM else { return }
        isProcessing = true
        let currentFilter   = filter
        let imagesToProcess = sourceImages

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let result: [UIImage] = autoreleasepool {
                imagesToProcess.map { img in
                    autoreleasepool {
                        vm.applyFilter(img, filter: currentFilter)
                    }
                }
            }

            DispatchQueue.main.async {
                self.processedImages = result
                self.isProcessing    = false
            }
        }
    }

    // MARK: - Filter Preview (thumbnail for color bar)
    func previewImage(for filterType: FilterType) -> UIImage? {
        guard let vm = docVM, let img = sourceImages.first else { return nil }
        return vm.applyFilter(img, filter: filterType)
    }

    // MARK: - Page Change
    func handlePageChange(to newPage: Int) {
        pageDrawings[currentPage] = canvasView.drawing
        canvasView.drawing        = pageDrawings[newPage] ?? PKDrawing()
        currentPage               = newPage
    }

    // MARK: - Rotate
    func rotateCurrent(left: Bool = false) {
        guard currentPage < processedImages.count else { return }
        processedImages[currentPage] = rotated(processedImages[currentPage], left: left)
    }

    private func rotated(_ image: UIImage, left: Bool) -> UIImage {
        let angle: CGFloat = left ? -.pi / 2 : .pi / 2
        let newSize = CGSize(width: image.size.height, height: image.size.width)

        return autoreleasepool {
            let renderer = UIGraphicsImageRenderer(size: newSize)
            return renderer.image { ctx in
                ctx.cgContext.translateBy(
                    x: left ? 0 : newSize.width,
                    y: left ? newSize.height : 0
                )
                ctx.cgContext.rotate(by: angle)
                image.draw(in: CGRect(origin: .zero, size: image.size))
            }
        }
    }

    // MARK: - Crop
    func applyCrop(imageViewSize: CGSize) {
        guard currentPage < processedImages.count else { return }
        let relative = CGRect(
            x:      cropRect.minX - imageFrame.minX,
            y:      cropRect.minY - imageFrame.minY,
            width:  cropRect.width,
            height: cropRect.height
        )
        if let cropped = cropImage(processedImages[currentPage],
                                   toRect: relative,
                                   viewSize: imageViewSize) {
            processedImages[currentPage] = cropped
        }
        cropRect = CGRect(x: 0.05, y: 0.05, width: 0.9, height: 0.9)
    }

    private func cropImage(_ image: UIImage,
                            toRect rect: CGRect,
                            viewSize: CGSize) -> UIImage? {
        let normalised = image.normalisedOrientation()
        guard let cgImage = normalised.cgImage else { return nil }

        let scaleX = CGFloat(cgImage.width)  / viewSize.width
        let scaleY = CGFloat(cgImage.height) / viewSize.height

        let cropZone = CGRect(
            x:      rect.origin.x * scaleX,
            y:      rect.origin.y * scaleY,
            width:  rect.width    * scaleX,
            height: rect.height   * scaleY
        ).integral

        guard let cropped = cgImage.cropping(to: cropZone) else { return nil }
        return UIImage(cgImage: cropped, scale: normalised.scale, orientation: .up)
    }

    // MARK: - Merge Drawing → Image
    func mergeDrawingToImage() {
        guard currentPage < processedImages.count else { return }
        let drawing = canvasView.drawing
        guard !drawing.strokes.isEmpty else { return }

        let img        = processedImages[currentPage]
        let canvasSize = canvasView.bounds.size
        guard canvasSize.width > 0, canvasSize.height > 0 else { return }

        let scaleX = img.size.width  / canvasSize.width
        let scaleY = img.size.height / canvasSize.height

        let merged: UIImage = autoreleasepool {
            let renderer = UIGraphicsImageRenderer(size: img.size)
            return renderer.image { ctx in
                img.draw(in: CGRect(origin: .zero, size: img.size))
                ctx.cgContext.scaleBy(x: scaleX, y: scaleY)
                drawing.image(from: CGRect(origin: .zero, size: canvasSize), scale: img.scale)
                       .draw(in: CGRect(origin: .zero, size: canvasSize))
            }
        }
        processedImages[currentPage] = merged
        canvasView.drawing = PKDrawing()
        pageDrawings.removeValue(forKey: currentPage)
    }

    // MARK: - Merge Text Overlays → Image
    func mergeTextToImage() {
        guard currentPage < processedImages.count, !textOverlays.isEmpty else {
            textOverlays.removeAll()
            return
        }

        let img = processedImages[currentPage]
        
        let merged = UIGraphicsImageRenderer(size: img.size).image { _ in
            img.draw(in: CGRect(origin: .zero, size: img.size))
            for overlay in textOverlays {
                print("=== MERGE DEBUG ===")
                print("position: \(overlay.position)")
                print("capturedFrame: \(overlay.capturedFrame)")
                print("imageFrame: \(imageFrame)")
                print("img.size: \(img.size)")

                // capturedFrame global coordinates mein hai
                let frame = overlay.capturedFrame.width > 0
                            ? overlay.capturedFrame
                            : imageFrame
                guard frame.width > 0, frame.height > 0 else { continue }

                let scaleX = img.size.width / frame.width
                let scaleY = img.size.height / frame.height
                let fontScale = min(scaleX, scaleY)

                let uiFont: UIFont = overlay.fontFamily == "System"
                    ? .boldSystemFont(ofSize: overlay.fontSize * fontScale)
                    : UIFont(name: overlay.fontFamily, size: overlay.fontSize * fontScale)
                      ?? .boldSystemFont(ofSize: overlay.fontSize * fontScale)

                let attrs: [NSAttributedString.Key: Any] = [
                    .font: uiFont,
                    .foregroundColor: UIColor(overlay.color)
                ]
                let ns = overlay.text as NSString
                let textSize = ns.size(withAttributes: attrs)

                // Global frame mein position — frame.minX/minY subtract karo
                // kyunki position normalized hai frame ke andar
                let pixelCenterX = overlay.position.x * img.size.width
                let pixelCenterY = overlay.position.y * img.size.height

                let drawPoint = CGPoint(
                    x: pixelCenterX - textSize.width / 2,
                    y: pixelCenterY - textSize.height / 2
                )
                ns.draw(at: drawPoint, withAttributes: attrs)
            }
        }
        processedImages[currentPage] = merged
        textOverlays.removeAll()
    }

    // MARK: - Add Text Overlay
    func addTextOverlay() {
        let trimmed = pendingText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        
        // imageFrame ab local hai (origin 0,0, size = image view size)
        let overlay = TextOverlay(
            text: trimmed,
            position: CGPoint(x: 0.5, y: 0.5),
            fontSize: selectedTextSize,
            color: selectedTextColor,
            fontFamily: selectedFontFamily,
            capturedFrame: imageFrame  // local frame
        )
        textOverlays.append(overlay)
        pendingText = ""
    }

    // MARK: - Save Flow
    func saveDocument(to folder: DocFolder) {
        pendingSaveFolder = folder
        showSecurePrompt  = true
    }

    func confirmSave(password: String?) {
        guard let folder = pendingSaveFolder, let vm = docVM else { return }
        let docID = UUID()
        if let pwd = password, !pwd.isEmpty {
            PasswordManager.save(pwd, docID: docID.uuidString)
        }
        vm.saveScannedDocument(to: folder, images: processedImages, name: docName, filter: filter, docID: docID)
        pendingSaveFolder = nil
    }

    func prepareForSave() {
        mergeDrawingToImage()
        mergeTextToImage()
    }
}
