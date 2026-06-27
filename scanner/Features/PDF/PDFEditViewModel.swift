//
//  PDFEditViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 18/04/26.
//

import SwiftUI
import PDFKit
import PencilKit
import Combine

// MARK: - PDF Edit Mode
enum PDFEditMode {
    case main, edit, color, crop, draw, addText, highlight, comment, shape
}

// MARK: - Shape Type
enum ShapeType: String, CaseIterable, Identifiable {
    case rectangle = "Rectangle"
    case square    = "Square"
    case ellipse   = "Ellipse"
    case triangle  = "Triangle"
    case diamond   = "Diamond"
    case star      = "Star"
    case heart     = "Heart"
    case arrow     = "Arrow"
    case cloud     = "Cloud"
    case polygon   = "Hexagon"
    case kite      = "Kite"
    case line      = "Line"
    case cube      = "Cube"
    case trefoil   = "Trefoil"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .rectangle: return "rectangle"
        case .square:    return "square"
        case .ellipse:   return "oval"
        case .triangle:  return "triangle"
        case .diamond:   return "diamond"
        case .star:      return "star"
        case .heart:     return "heart"
        case .arrow:     return "arrowshape.right"
        case .cloud:     return "cloud"
        case .polygon:   return "hexagon"
        case .kite:      return "rhombus"
        case .line:      return "minus"
        case .cube:      return "cube"
        case .trefoil:   return "seal"
        }
    }
}

// MARK: - Highlight Overlay
struct HighlightOverlay: Identifiable {
    let id    = UUID()
    var rect:  CGRect
    var color: Color = .yellow
}

// MARK: - Shape Overlay
struct ShapeOverlay: Identifiable {
    let id        = UUID()
    var rect:     CGRect
    var shapeType: ShapeType
    var color:    Color   = .blue
    var lineWidth: CGFloat = 2.5
}

// MARK: - Comment Overlay
struct CommentOverlay: Identifiable {
    let id         = UUID()
    var position:  CGPoint
    var text:      String
    var isExpanded: Bool = false
}

// MARK: - PDF Edit ViewModel
final class PDFEditViewModel: ObservableObject {

    // MARK: Published — State
    @Published var editMode:     PDFEditMode = .main
    @Published var currentPage:  Int         = 0
    @Published var pageImages:   [UIImage]   = []
    @Published var isProcessing: Bool        = false

    // MARK: Published — Editing
    @Published var currentFilter:     FilterType  = .original
    @Published var cropRect:          CGRect      = CGRect(x: 0.05, y: 0.05, width: 0.9, height: 0.9)
    @Published var textOverlays:      [TextOverlay]       = []
    @Published var highlightOverlays: [HighlightOverlay]  = []
    @Published var commentOverlays:   [CommentOverlay]    = []
    @Published var shapeOverlays:     [ShapeOverlay]      = []
    @Published var selectedTextSize:   CGFloat = 18
    @Published var selectedTextColor:  Color   = .black
    @Published var selectedFontFamily: String  = "System"
    
    @Published var imageFrame: CGRect = .zero        // global — crop/highlight ke liye
    @Published var imageLocalSize: CGSize = .zero    // local size — text ke liye
    
    private var originalPageImages: [UIImage] = []
    @Published var showTextInput:     Bool         = false
    @Published var pendingText:       String       = ""
//    @Published var imageFrame:        CGRect       = .zero
    @Published var canvasSize:        CGSize       = .zero

    // MARK: Published — Highlight
    @Published var selectedHighlightColor: Color  = .yellow
    @Published var highlightDragRect:      CGRect? = nil

    // MARK: Published — Shape
    @Published var selectedShapeType:      ShapeType = .rectangle
    @Published var selectedShapeColor:     Color     = .blue
    @Published var shapeDragRect:          CGRect?   = nil
    @Published var showShapePickerPopup:   Bool      = false

    // MARK: Published — Comment
    @Published var showCommentInput:       Bool    = false
    @Published var showCommentSheet:       Bool    = false
    @Published var pendingComment:         String  = ""
    @Published var pendingCommentPosition: CGPoint = .zero
    @Published var expandedCommentID:      UUID?   = nil

    // MARK: Published — Export
    @Published var showShareSheet: Bool = false
    @Published var exportedURL:    URL? = nil

    // MARK: PencilKit
    var canvasView   = PKCanvasView()
    var toolPicker   = PKToolPicker()
    var pageDrawings = [Int: PKDrawing]()
    var mergeFrame: CGRect = .zero


    // MARK: Private
    private let ciContext = CIContext()
    private var filterPreviewCache: [Int: [FilterType: UIImage]] = [:]

    // MARK: - Reset
    func reset() {
        pageImages           = []
        originalPageImages   = []
        filterPreviewCache   = [:]
        editMode             = .main
        currentFilter        = .original
        textOverlays         = []
        highlightOverlays    = []
        commentOverlays      = []
        shapeOverlays        = []
        pageDrawings         = [:]
        currentPage          = 0
        canvasSize           = .zero
        canvasView.drawing   = PKDrawing()
        expandedCommentID    = nil
        showCommentSheet     = false
        showShapePickerPopup = false
    }

    // MARK: - Render PDF → UIImages
    func renderPDFToImages(doc: PDFDocument, dpi: CGFloat = 150, completion: (() -> Void)? = nil) {
        isProcessing = true
        let scale    = dpi / 72.0

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            var images = [UIImage]()

            for i in 0..<doc.pageCount {
                guard let page = doc.page(at: i) else { continue }
                let mediaBox = page.bounds(for: .mediaBox)
                let size     = CGSize(width: mediaBox.width * scale, height: mediaBox.height * scale)

                let img = UIGraphicsImageRenderer(size: size).image { ctx in
                    let cg = ctx.cgContext
                    UIColor.white.setFill()
                    ctx.fill(CGRect(origin: .zero, size: size))
                    cg.translateBy(x: 0, y: size.height)
                    cg.scaleBy(x: scale, y: -scale)
                    cg.translateBy(x: -mediaBox.origin.x, y: -mediaBox.origin.y)
                    page.draw(with: .mediaBox, to: cg)
                }
                images.append(img)
            }

            DispatchQueue.main.async {
                self.pageImages   = images
                self.originalPageImages = images
                self.isProcessing = false
                completion?()
                
                DispatchQueue.global(qos: .background).async {
                        var cache: [Int: [FilterType: UIImage]] = [:]
                        for (i, img) in images.enumerated() {
                            cache[i] = [:]
                            for filter in FilterType.allCases {
                                cache[i]?[filter] = self.applyFilter(img, filter: filter)
                            }
                        }
                        DispatchQueue.main.async {
                            self.filterPreviewCache = cache
                        }
                    }
            }
        }
    }

    // MARK: - Page Change
    func handlePageChange(to newPage: Int) {
        pageDrawings[currentPage] = canvasView.drawing
        currentPage               = newPage
        if editMode == .draw {
            canvasView.drawing = pageDrawings[newPage] ?? PKDrawing()
        }
    }

    // MARK: - Rotate
    func rotateCurrent(pageIndex: Int, left: Bool = false) {
        guard pageIndex < pageImages.count else { return }
        pageImages[pageIndex] = rotated(pageImages[pageIndex], left: left)
    }

    private func rotated(_ image: UIImage, left: Bool) -> UIImage {
        let angle: CGFloat = left ? -.pi / 2 : .pi / 2
        let newSize = CGSize(width: image.size.height, height: image.size.width)
        return UIGraphicsImageRenderer(size: newSize).image { ctx in
            ctx.cgContext.translateBy(x: left ? 0 : newSize.width, y: left ? newSize.height : 0)
            ctx.cgContext.rotate(by: angle)
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    // MARK: - Crop
    func applyCrop(pageIndex: Int) {
        guard pageIndex < pageImages.count,
              imageFrame.width > 0, imageFrame.height > 0 else { return }

        let img = pageImages[pageIndex]
        guard let cgImage = img.cgImage else { return }

        let relX = (cropRect.minX - imageFrame.minX) / imageFrame.width
        let relY = (cropRect.minY - imageFrame.minY) / imageFrame.height
        let relW = cropRect.width  / imageFrame.width
        let relH = cropRect.height / imageFrame.height

        let cgW = CGFloat(cgImage.width)
        let cgH = CGFloat(cgImage.height)

        let pixelRect = CGRect(
            x:      (relX * cgW).rounded(),
            y:      (relY * cgH).rounded(),
            width:  (relW * cgW).rounded(),
            height: (relH * cgH).rounded()
        )
        let safeRect = pixelRect.intersection(CGRect(origin: .zero, size: CGSize(width: cgW, height: cgH)))

        if let cropped = cgImage.cropping(to: safeRect) {
            pageImages[pageIndex] = UIImage(cgImage: cropped, scale: img.scale, orientation: img.imageOrientation)
        }
        cropRect = CGRect(x: 0.05, y: 0.05, width: 0.9, height: 0.9)
    }

    // MARK: - Filter
    func filterPreview(for filterType: FilterType, pageIndex: Int) -> UIImage? {
        guard pageIndex < originalPageImages.count else { return nil }
        
        if let cached = filterPreviewCache[pageIndex]?[filterType] {
            return cached
        }
        
        let preview = applyFilter(originalPageImages[pageIndex], filter: filterType)
        if filterPreviewCache[pageIndex] == nil {
            filterPreviewCache[pageIndex] = [:]
        }
        filterPreviewCache[pageIndex]?[filterType] = preview
        return preview
    }

    func applyFilterToCurrentPage(pageIndex: Int) {
        guard pageIndex < pageImages.count,
              pageIndex < originalPageImages.count else { return }
        pageImages[pageIndex] = applyFilter(originalPageImages[pageIndex], filter: currentFilter)
    }

    private func applyFilter(_ image: UIImage, filter: FilterType) -> UIImage {
        guard filter != .original,
              let ciImage = CIImage(image: image) else { return image }

        var output = ciImage

        switch filter {
        case .original:
            break

        case .grayscale:
            let f = CIFilter(name: "CIColorControls")!
            f.setValue(ciImage, forKey: kCIInputImageKey)
            f.setValue(0.0, forKey: kCIInputSaturationKey)
            output = f.outputImage ?? ciImage

        case .sharpBlack:
            let f1 = CIFilter(name: "CIColorControls")!
            f1.setValue(ciImage, forKey: kCIInputImageKey)
            f1.setValue(0.0,  forKey: kCIInputSaturationKey)
            let f2 = CIFilter(name: "CIColorControls")!
            f2.setValue(f1.outputImage ?? ciImage, forKey: kCIInputImageKey)
            f2.setValue(2.2,  forKey: kCIInputContrastKey)
            f2.setValue(-0.1, forKey: kCIInputBrightnessKey)
            output = f2.outputImage ?? ciImage

        case .photo:
            let f = CIFilter(name: "CIColorControls")!
            f.setValue(ciImage, forKey: kCIInputImageKey)
            f.setValue(1.15, forKey: kCIInputContrastKey)
            f.setValue(1.2,  forKey: kCIInputSaturationKey)
            f.setValue(0.02, forKey: kCIInputBrightnessKey)
            output = f.outputImage ?? ciImage

        case .magic:
            let f1 = CIFilter(name: "CIColorControls")!
            f1.setValue(ciImage, forKey: kCIInputImageKey)
            f1.setValue(1.1, forKey: kCIInputContrastKey)
            f1.setValue(1.3, forKey: kCIInputSaturationKey)
            let f2 = CIFilter(name: "CIHueAdjust")!
            f2.setValue(f1.outputImage ?? ciImage, forKey: kCIInputImageKey)
            f2.setValue(0.1, forKey: kCIInputAngleKey)
            output = f2.outputImage ?? ciImage
        }

        guard let cg = ciContext.createCGImage(output, from: output.extent) else { return image }
        return UIImage(cgImage: cg, scale: image.scale, orientation: image.imageOrientation)
    }

    func mergeDrawingToImage(pageIndex: Int) {
        guard pageIndex < pageImages.count else { return }

        pageDrawings[pageIndex] = canvasView.drawing
        let drawing = pageDrawings[pageIndex] ?? canvasView.drawing
        guard !drawing.strokes.isEmpty else {
            canvasView.drawing = PKDrawing()
            pageDrawings.removeValue(forKey: pageIndex)
            return
        }

        let img    = pageImages[pageIndex]
        let cvSize = canvasSize
        guard cvSize.width > 0, cvSize.height > 0 else { return }

        let merged = UIGraphicsImageRenderer(size: img.size).image { _ in
            img.draw(in: CGRect(origin: .zero, size: img.size))
            drawing.image(from: CGRect(origin: .zero, size: cvSize), scale: img.scale)
                   .draw(in: CGRect(origin: .zero, size: img.size))
        }
        pageImages[pageIndex] = merged
        canvasView.drawing    = PKDrawing()
        pageDrawings.removeValue(forKey: pageIndex)
    }

    func mergeTextToImage(pageIndex: Int) {
        guard pageIndex < pageImages.count, !textOverlays.isEmpty else {
            textOverlays.removeAll()
            return
        }

        let img = pageImages[pageIndex]

        let merged = UIGraphicsImageRenderer(size: img.size).image { _ in
            img.draw(in: CGRect(origin: .zero, size: img.size))

            for overlay in self.textOverlays {
                let frame = overlay.capturedFrame.width > 0
                            ? overlay.capturedFrame
                            : self.imageFrame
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

                // Display mein: displayY = frame.minY + position.y * frame.height
                // Merge mein same relative position chahiye:
                // Pehle absolute screen Y nikalo, phir frame ke andar relative nikalo
                let absoluteX = frame.minX + overlay.position.x * frame.width
                let absoluteY = frame.minY + overlay.position.y * frame.height
                
                // Ab frame ke andar relative position (0-1):
                let relativeX = (absoluteX - frame.minX) / frame.width  // = position.x
                let relativeY = (absoluteY - frame.minY) / frame.height  // = position.y
                
                // Image pixel coordinates:
                let pixelCenterX = overlay.position.x * img.size.width
                let pixelCenterY = overlay.position.y * img.size.height

                let drawPoint = CGPoint(
                    x: pixelCenterX - textSize.width / 2,
                    y: pixelCenterY - textSize.height / 2
                )
                ns.draw(at: drawPoint, withAttributes: attrs)
            }
        }
        pageImages[pageIndex] = merged
        textOverlays.removeAll()
        mergeFrame = .zero
    }
    
    func mergeHighlightsToImage(pageIndex: Int) {
        guard pageIndex < pageImages.count, !highlightOverlays.isEmpty else {
            highlightOverlays.removeAll()
            return
        }

        let img = pageImages[pageIndex]
        guard imageFrame.width > 0, imageFrame.height > 0 else { return }
        let scaleX = img.size.width  / imageFrame.width
        let scaleY = img.size.height / imageFrame.height

        let merged = UIGraphicsImageRenderer(size: img.size).image { ctx in
            img.draw(in: CGRect(origin: .zero, size: img.size))
            for hl in self.highlightOverlays {
                let pixelRect = CGRect(
                    x:      hl.rect.minX * scaleX,
                    y:      hl.rect.minY * scaleY,
                    width:  hl.rect.width  * scaleX,
                    height: hl.rect.height * scaleY
                )
                UIColor(hl.color).withAlphaComponent(0.4).setFill()
                ctx.cgContext.fill(pixelRect)
            }
        }
        pageImages[pageIndex] = merged
        highlightOverlays.removeAll()
    }

    // MARK: - Merge Shapes → Image
    func mergeShapesToImage(pageIndex: Int) {
        guard pageIndex < pageImages.count, !shapeOverlays.isEmpty else {
            shapeOverlays.removeAll()
            return
        }

        let img = pageImages[pageIndex]
        guard imageFrame.width > 0, imageFrame.height > 0 else { return }
        let scaleX = img.size.width  / imageFrame.width
        let scaleY = img.size.height / imageFrame.height

        let merged = UIGraphicsImageRenderer(size: img.size).image { ctx in
            img.draw(in: CGRect(origin: .zero, size: img.size))
            let cg = ctx.cgContext

            for shape in self.shapeOverlays {
                let pixelRect = CGRect(
                    x:      shape.rect.minX * scaleX,
                    y:      shape.rect.minY * scaleY,
                    width:  shape.rect.width  * scaleX,
                    height: shape.rect.height * scaleY
                )
                let avgScale = (scaleX + scaleY) / 2
                cg.setStrokeColor(UIColor(shape.color).cgColor)
                cg.setLineWidth(shape.lineWidth * avgScale)
                cg.setLineCap(.round)
                cg.setLineJoin(.round)

                let path: CGPath
                switch shape.shapeType {
                case .rectangle:
                    path = CGPath(rect: pixelRect, transform: nil)

                case .square:
                    let side = min(pixelRect.width, pixelRect.height)
                    let squareRect = CGRect(x: pixelRect.minX, y: pixelRect.minY,
                                           width: side, height: side)
                    path = CGPath(rect: squareRect, transform: nil)

                case .ellipse:
                    path = CGPath(ellipseIn: pixelRect, transform: nil)

                case .triangle:
                    path = Self.trianglePath(in: pixelRect)

                case .diamond:
                    path = Self.diamondPath(in: pixelRect)

                case .star:
                    path = Self.starPath(in: pixelRect)

                case .heart:
                    path = Self.heartPath(in: pixelRect)

                case .arrow:
                    path = Self.arrowPath(in: pixelRect)

                case .polygon:
                    path = Self.hexagonPath(in: pixelRect)

                case .cloud:
                    path = Self.cloudPath(in: pixelRect)

                case .kite:
                    path = Self.kitePath(in: pixelRect)

                case .line:
                    path = Self.linePath(in: pixelRect)

                case .cube:
                    path = Self.cubePath(in: pixelRect)

                case .trefoil:
                    path = Self.trefoilPath(in: pixelRect)
                }

                cg.addPath(path)
                cg.strokePath()
            }
        }
        pageImages[pageIndex] = merged
        shapeOverlays.removeAll()
    }

    // MARK: - Shape Path Helpers

    static func trianglePath(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        path.move(to:    CGPoint(x: rect.midX,  y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX,  y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX,  y: rect.maxY))
        path.closeSubpath()
        return path
    }

    static func diamondPath(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        path.move(to:    CGPoint(x: rect.midX,  y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX,  y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX,  y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX,  y: rect.midY))
        path.closeSubpath()
        return path
    }

    static func starPath(in rect: CGRect) -> CGPath {
        let cx      = rect.midX
        let cy      = rect.midY
        let outerR  = min(rect.width, rect.height) / 2
        let innerR  = outerR * 0.42
        let points  = 5
        let path    = CGMutablePath()
        for i in 0..<(points * 2) {
            let angle = CGFloat(i) * .pi / CGFloat(points) - .pi / 2
            let r     = i.isMultiple(of: 2) ? outerR : innerR
            let pt    = CGPoint(x: cx + r * cos(angle), y: cy + r * sin(angle))
            i == 0 ? path.move(to: pt) : path.addLine(to: pt)
        }
        path.closeSubpath()
        return path
    }

    static func heartPath(in rect: CGRect) -> CGPath {
        let w  = rect.width,  h  = rect.height
        let x  = rect.minX,   y  = rect.minY
        let path = CGMutablePath()
        path.move(to: CGPoint(x: x + w * 0.50, y: y + h * 0.90))
      
        path.addCurve(
            to:       CGPoint(x: x,             y: y + h * 0.35),
            control1: CGPoint(x: x + w * 0.08,  y: y + h * 0.80),
            control2: CGPoint(x: x,             y: y + h * 0.60)
        )

        path.addCurve(
            to:       CGPoint(x: x + w * 0.50,  y: y + h * 0.22),
            control1: CGPoint(x: x,             y: y + h * 0.08),
            control2: CGPoint(x: x + w * 0.50,  y: y + h * 0.28)
        )
       
        path.addCurve(
            to:       CGPoint(x: x + w,         y: y + h * 0.35),
            control1: CGPoint(x: x + w * 0.50,  y: y + h * 0.28),
            control2: CGPoint(x: x + w,         y: y + h * 0.08)
        )
       
        path.addCurve(
            to:       CGPoint(x: x + w * 0.50,  y: y + h * 0.90),
            control1: CGPoint(x: x + w,         y: y + h * 0.60),
            control2: CGPoint(x: x + w * 0.92,  y: y + h * 0.80)
        )
        path.closeSubpath()
        return path
    }

    static func arrowPath(in rect: CGRect) -> CGPath {
        let w      = rect.width,  h = rect.height
        let x      = rect.minX,   y = rect.minY
        let shaftH = h * 0.36
        let sy1    = y + (h - shaftH) / 2
        let sy2    = sy1 + shaftH
        let neckX  = x + w * 0.60

        let path = CGMutablePath()
        path.move(to:    CGPoint(x: x,      y: sy1))
        path.addLine(to: CGPoint(x: neckX,  y: sy1))
        path.addLine(to: CGPoint(x: neckX,  y: y))
        path.addLine(to: CGPoint(x: x + w,  y: y + h * 0.50))
        path.addLine(to: CGPoint(x: neckX,  y: y + h))
        path.addLine(to: CGPoint(x: neckX,  y: sy2))
        path.addLine(to: CGPoint(x: x,      y: sy2))
        path.closeSubpath()
        return path
    }

    private static func hexagonPath(in rect: CGRect) -> CGPath {
        let cx     = rect.midX
        let cy     = rect.midY
        let radius = min(rect.width, rect.height) / 2
        let path   = CGMutablePath()
        for i in 0..<6 {
            let angle = (2 * CGFloat.pi * CGFloat(i) / 6) - .pi / 2
            let pt    = CGPoint(x: cx + radius * cos(angle), y: cy + radius * sin(angle))
            i == 0 ? path.move(to: pt) : path.addLine(to: pt)
        }
        path.closeSubpath()
        return path
    }

    private static func cloudPath(in rect: CGRect) -> CGPath {
        let w = rect.width, h = rect.height
        let ox = rect.minX, oy = rect.minY
        let path = CGMutablePath()
        path.addArc(center: CGPoint(x: ox + w * 0.20, y: oy + h * 0.68),
                    radius: h * 0.18, startAngle: .pi * 0.6, endAngle: .pi * 1.5, clockwise: false)
        path.addArc(center: CGPoint(x: ox + w * 0.33, y: oy + h * 0.45),
                    radius: h * 0.24, startAngle: .pi * 1.5, endAngle: .pi * 1.9, clockwise: false)
        path.addArc(center: CGPoint(x: ox + w * 0.52, y: oy + h * 0.32),
                    radius: h * 0.27, startAngle: .pi * 1.1, endAngle: .pi * 0.0, clockwise: false)
        path.addArc(center: CGPoint(x: ox + w * 0.72, y: oy + h * 0.45),
                    radius: h * 0.21, startAngle: .pi * 1.0, endAngle: .pi * 1.55, clockwise: false)
        path.addArc(center: CGPoint(x: ox + w * 0.82, y: oy + h * 0.68),
                    radius: h * 0.16, startAngle: .pi * 1.55, endAngle: .pi * 0.0, clockwise: false)
        path.addLine(to: CGPoint(x: ox + w * 0.18, y: oy + h * 0.84))
        path.closeSubpath()
        return path
    }

    static func kitePath(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        path.move(to:    CGPoint(x: rect.midX,          y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX,          y: rect.minY + rect.height * 0.42))
        path.addLine(to: CGPoint(x: rect.midX,          y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX,          y: rect.minY + rect.height * 0.42))
        path.closeSubpath()
        return path
    }

    static func linePath(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        path.move(to:    CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }

    static func cubePath(in rect: CGRect) -> CGPath {
        let w  = rect.width,  h  = rect.height
        let x  = rect.minX,   y  = rect.minY
        let d  = min(w, h) * 0.28   // depth offset

        // Front-face corners
        let fTL = CGPoint(x: x,         y: y + d)
        let fTR = CGPoint(x: x + w - d, y: y + d)
        let fBL = CGPoint(x: x,         y: y + h)
        let fBR = CGPoint(x: x + w - d, y: y + h)

        // Back-face corners (shifted by d up/right)
        let bTL = CGPoint(x: x + d,     y: y)
        let bTR = CGPoint(x: x + w,     y: y)
        let bBR = CGPoint(x: x + w,     y: y + h - d)

        let path = CGMutablePath()

        // Front face
        path.move(to: fTL)
        path.addLine(to: fTR)
        path.addLine(to: fBR)
        path.addLine(to: fBL)
        path.closeSubpath()

        // Top face (parallelogram)
        path.move(to: fTL)
        path.addLine(to: bTL)
        path.addLine(to: bTR)
        path.addLine(to: fTR)
        path.closeSubpath()

        // Right face (parallelogram)
        path.move(to: fTR)
        path.addLine(to: bTR)
        path.addLine(to: bBR)
        path.addLine(to: fBR)
        path.closeSubpath()

        return path
    }

    static func trefoilPath(in rect: CGRect) -> CGPath {
        let cx  = rect.midX
        let cy  = rect.midY
        let r   = min(rect.width, rect.height) * 0.27
        let off = r * 0.85

        let path = CGMutablePath()
       
        path.addEllipse(in: CGRect(x: cx - r,            y: cy - off - r,    width: r * 2, height: r * 2))
       
        path.addEllipse(in: CGRect(x: cx - off * 0.87 - r, y: cy + off * 0.5 - r, width: r * 2, height: r * 2))
       
        path.addEllipse(in: CGRect(x: cx + off * 0.87 - r, y: cy + off * 0.5 - r, width: r * 2, height: r * 2))
        return path
    }

    // MARK: - Add Shape from Drag Rect
    func commitShape(rect: CGRect) {
        guard rect.width > 5, rect.height > 5 else { return }
        
        let finalRect: CGRect
        if selectedShapeType == .square {
            let side = min(rect.width, rect.height)
            finalRect = CGRect(origin: rect.origin, size: CGSize(width: side, height: side))
        } else {
            finalRect = rect
        }
        shapeOverlays.append(ShapeOverlay(rect: finalRect,
                                          shapeType: selectedShapeType,
                                          color: selectedShapeColor))
        shapeDragRect = nil
    }

    // MARK: - Merge Comments → Image
    func mergeCommentsToImage(pageIndex: Int) {
        guard pageIndex < pageImages.count, !commentOverlays.isEmpty else {
            commentOverlays.removeAll()
            return
        }

        let img    = pageImages[pageIndex]
        guard imageFrame.width > 0, imageFrame.height > 0 else { return }
        let scaleX  = img.size.width  / imageFrame.width
        let scaleY  = img.size.height / imageFrame.height
        let pinSize: CGFloat = 24 * scaleX

        let merged = UIGraphicsImageRenderer(size: img.size).image { ctx in
            img.draw(in: CGRect(origin: .zero, size: img.size))
            for comment in self.commentOverlays {
                let px = comment.position.x * scaleX
                let py = comment.position.y * scaleY

                let pinRect = CGRect(x: px - pinSize / 2,
                                     y: py - pinSize / 2,
                                     width: pinSize, height: pinSize)
                UIColor.systemOrange.setFill()
                ctx.cgContext.fillEllipse(in: pinRect)

                let pinAttrs: [NSAttributedString.Key: Any] = [
                    .font:            UIFont.boldSystemFont(ofSize: pinSize * 0.55),
                    .foregroundColor: UIColor.white
                ]
                let label = "✉" as NSString
                let labelSize = label.size(withAttributes: pinAttrs)
                label.draw(at: CGPoint(
                    x: pinRect.midX - labelSize.width  / 2,
                    y: pinRect.midY - labelSize.height / 2
                ), withAttributes: pinAttrs)
            }
        }
        pageImages[pageIndex] = merged
        expandedCommentID = nil
        showCommentSheet  = false
    }

    // MARK: - Add Text Overlay
    func addTextOverlay() {
        let trimmed = pendingText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let overlay = TextOverlay(
            text: trimmed,
            position: CGPoint(x: 0.5, y: 0.5),
            fontSize: selectedTextSize,
            color: selectedTextColor,
            fontFamily: selectedFontFamily,
            capturedFrame: CGRect(origin: .zero, size: imageLocalSize)
        )
        textOverlays.append(overlay)
        pendingText = ""
    }
    
    // MARK: - Add Comment Overlay
    func addCommentOverlay() {
        let trimmed = pendingComment.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            pendingComment = ""
            return
        }
        commentOverlays.append(CommentOverlay(position: pendingCommentPosition, text: trimmed))
        pendingComment = ""
    }

    // MARK: - Add Highlight from Drag Rect
    func commitHighlight(rect: CGRect) {
        guard rect.width > 5, rect.height > 5 else { return }
        highlightOverlays.append(HighlightOverlay(rect: rect, color: selectedHighlightColor))
        highlightDragRect = nil
    }

    // MARK: - Export PDF
    func exportEditedPDF() {
        guard !pageImages.isEmpty else { return }
        isProcessing = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let outURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("EditedPDF_\(Int(Date().timeIntervalSince1970)).pdf")

            let pdfRenderer = UIGraphicsPDFRenderer(
                bounds: CGRect(origin: .zero, size: CGSize(width: 595.2, height: 841.8))
            )

            try? pdfRenderer.writePDF(to: outURL) { ctx in
                for img in self.pageImages {
                    let w = CGFloat(595.2)
                    let h = w * (img.size.height / img.size.width)
                    let pageRect = CGRect(x: 0, y: 0, width: w, height: h)
                    ctx.beginPage(withBounds: pageRect, pageInfo: [:])
                    img.draw(in: pageRect)
                }
            }

            DispatchQueue.main.async {
                self.exportedURL    = outURL
                self.isProcessing   = false
                self.showShareSheet = true
            }
        }
    }
}
