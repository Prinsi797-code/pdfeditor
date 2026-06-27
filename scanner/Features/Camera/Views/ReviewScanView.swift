//
//  ReviewScanView.swift
//  scanner
//

import SwiftUI
import PencilKit
import Combine

// MARK: - ReviewScanView

struct ReviewScanView: View {
    @EnvironmentObject private var vm:       DocScannerViewModel
    @EnvironmentObject private var settings: SettingsModel
    @Environment(\.dismiss) private var dismiss
    

    @StateObject private var rvm: ReviewScanViewModel

    // Passed-in props (read-only after init)
    private let images:  [UIImage]
    private let onSave:  (DocFolder, String) -> Void
    private let onRetake: () -> Void

    init(
        images:   [UIImage],
        filter:   FilterType,
        onSave:   @escaping (DocFolder, String) -> Void,
        onRetake: @escaping () -> Void
    ) {
        self.images   = images
        self.onSave   = onSave
        self.onRetake = onRetake
        _rvm = StateObject(wrappedValue: ReviewScanViewModel(filter: filter))
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                pageCountLabel
                imageArea
                dotIndicator
                bottomBarSwitch
            }
        }
        .sheet(isPresented: $rvm.showFolderPicker) { folderPickerSheet }
        .sheet(isPresented: $rvm.showSecurePrompt) { securePromptSheet }
        .onAppear { rvm.configure(vm: vm, settings: settings, images: images) }
        .onChange(of: rvm.filter) { _ in rvm.reprocessImages() }
        .onChange(of: rvm.currentPage) { rvm.handlePageChange(to: $0) }
    }

    private var securePromptSheet: some View {
        SecureDocumentSheet(
            docName: rvm.docName
        ) { password in
            rvm.confirmSave(password: password)
            dismiss()
        }
        .environmentObject(settings)
    }
    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .foregroundColor(.primary)
                    .font(.system(size: 17, weight: .medium))
                    .padding(8)
            }

            TextField("Document name", text: $rvm.docName)
                .font(.system(size: 15, weight: .medium))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            Button {} label: {
                Image(systemName: "questionmark.circle")
                    .foregroundColor(.primary)
                    .font(.system(size: 17))
                    .padding(8)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .bottom)
    }

    // MARK: - Page Count Label

    @ViewBuilder
    private var pageCountLabel: some View {
        if rvm.processedImages.count > 1 {
            Text("Page \(rvm.currentPage + 1) of \(rvm.processedImages.count)")
                .font(.system(size: 13))
                .foregroundColor(.gray)
                .padding(.top, 6)
        }
    }

    // MARK: - Image Area

    private var imageArea: some View {
        ZStack {
            if rvm.processedImages.isEmpty {
                ProgressView("Processing...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                pageTabView
                if rvm.bottomMode == .crop {
                    CropOverlayView(cropRect: $rvm.cropRect, imageFrame: rvm.imageFrame)
                }
                textOverlayLayer
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // ✅ ZStack ka global Y capture karo
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear {
                        rvm.imageAreaOriginY = geo.frame(in: .global).minY
                    }
                    .onChange(of: geo.frame(in: .global).minY) { newY in
                        rvm.imageAreaOriginY = newY
                    }
            }
        )
    }

    private var pageTabView: some View {
        TabView(selection: $rvm.currentPage) {
            ForEach(rvm.processedImages.indices, id: \.self) { i in
                Image(uiImage: rvm.processedImages[i])
                    .resizable()
                    .scaledToFit()
                    // ✅ Canvas directly image ke upar — perfect alignment
                    .overlay(
                        Group {
                            if rvm.bottomMode == .draw {
                                PKCanvasRepresentable(
                                    canvasView: Binding(
                                        get: { rvm.canvasView },
                                        set: { rvm.canvasView = $0 }
                                    ),
                                    toolPicker: rvm.toolPicker
                                )
                            }
                        }
                    )
                    .overlay(frameCapture)
                    .padding(16)
                    .tag(i)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: rvm.currentPage) { _ in
            rvm.imageFrame = .zero
        }
    }
    
    private var frameCapture: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear {
                    DispatchQueue.main.async {
                        rvm.imageFrame = geo.frame(in: .global)
                    }
                }
                .onChange(of: geo.frame(in: .global)) { newFrame in
                    rvm.imageFrame = newFrame
                }
        }
    }

    private var drawingCanvas: some View {
        PKCanvasRepresentable(
            canvasView: Binding(
                get: { rvm.canvasView },
                set: { rvm.canvasView = $0 }
            ),
            toolPicker: rvm.toolPicker
        )
        .frame(width: rvm.imageFrame.width, height: rvm.imageFrame.height)
        .offset(x: rvm.imageFrame.minX, y: rvm.imageFrame.minY)
        .allowsHitTesting(true)
    }

    private var textOverlayLayer: some View {
        ZStack {
            ForEach($rvm.textOverlays) { $overlay in
                DraggableTextView(
                    overlay: $overlay
//                    imageFrame: rvm.imageFrame
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }

    // MARK: - Dot Indicator

    @ViewBuilder
    private var dotIndicator: some View {
        if rvm.processedImages.count > 1 {
            HStack(spacing: 6) {
                ForEach(rvm.processedImages.indices, id: \.self) { i in
                    Circle()
                        .fill(i == rvm.currentPage
                              ? rvm.accentColor
                              : Color.gray.opacity(0.4))
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.bottom, 4)
        }
    }

    // MARK: - Bottom Bar Router

    @ViewBuilder
    private var bottomBarSwitch: some View {
        switch rvm.bottomMode {
        case .main:    MainBottomBar(rvm: rvm, dismiss: dismiss, onRetake: onRetake)
        case .edit:    EditBottomBar(rvm: rvm, dismiss: dismiss)
        case .color:   ColorBottomBar(rvm: rvm, dismiss: dismiss)
        case .crop:    CropBottomBar(rvm: rvm)
        case .draw:    DrawBottomBar(rvm: rvm)
        case .addText: TextBottomBar(rvm: rvm)
        }
    }

    // MARK: - Folder Picker Sheet

    private var folderPickerSheet: some View {
        FolderPickerView(
            folders: vm.folders,          // ← add this
            selectedFolder: .constant(vm.folders.first as DocFolder?),
            docName: $rvm.docName
        ) { folder in
            rvm.pendingSaveFolder = folder
            rvm.showFolderPicker  = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                rvm.showSecurePrompt = true
            }
        }
        .environmentObject(vm)
    }
}

// MARK: - Draggable Text View
//struct DraggableTextView: View {
//    @Binding var overlay: TextOverlay
//    var imageFrame: CGRect
//
//    @State private var dragOffset: CGSize = .zero
//    @State private var startNorm:  CGPoint = .zero   // non-optional — safer
//    @State private var startFrame: CGRect  = .zero   // non-optional — safer
//    @State private var isDragging: Bool    = false   // simple Bool flag
//
//    var body: some View {
//        let uiFont: UIFont = overlay.fontFamily == "System"
//            ? .boldSystemFont(ofSize: overlay.fontSize)
//            : UIFont(name: overlay.fontFamily, size: overlay.fontSize)
//              ?? .boldSystemFont(ofSize: overlay.fontSize)
//
//        let displayX = imageFrame.minX + overlay.position.x * imageFrame.width
//                     + dragOffset.width
//        let displayY = imageFrame.minY + overlay.position.y * imageFrame.height
//                     + dragOffset.height
//
//        Text(overlay.text)
//            .font(Font(uiFont))
//            .foregroundColor(overlay.color)
//            .fixedSize()
//            .padding(6)
//            .background(
//                RoundedRectangle(cornerRadius: 4)
//                    .stroke(Color.blue.opacity(0.6), lineWidth: 1)
//            )
//            .position(x: displayX, y: displayY)
//            .gesture(
//                DragGesture(minimumDistance: 1)
//                    .onChanged { val in
//                        if !isDragging {
//                            startNorm  = overlay.position
//                            startFrame = imageFrame
//                            isDragging = true
//                        }
//                        dragOffset = val.translation
//                    }
//                    .onEnded { val in
//                        let frame = startFrame.width > 0 ? startFrame : imageFrame
//                        guard frame.width > 0, frame.height > 0 else {
//                            dragOffset = .zero; isDragging = false; return
//                        }
//
//                        // Translation ko frame width/height se normalize karo
//                        let deltaNormX = val.translation.width / frame.width
//                        let deltaNormY = val.translation.height / frame.height
//
//                        let newNormX = min(max(startNorm.x + deltaNormX, 0), 1)
//                        let newNormY = min(max(startNorm.y + deltaNormY, 0), 1)
//
//                        overlay.position = CGPoint(x: newNormX, y: newNormY)
//                        overlay.capturedFrame = imageFrame
//                        dragOffset = .zero
//                        isDragging = false
//                    }
//            )
//    }
//}
struct DraggableTextView: View {
    @Binding var overlay: TextOverlay
    
    @State private var dragOffset: CGSize = .zero
    @State private var startNorm: CGPoint = .zero
    @State private var isDragging = false

    var body: some View {
        GeometryReader { geo in
            let frame = geo.frame(in: .local)  // always (0,0,w,h)
            
            let displayX = overlay.position.x * frame.width + dragOffset.width
            let displayY = overlay.position.y * frame.height + dragOffset.height
            
            let uiFont: UIFont = overlay.fontFamily == "System"
                ? .boldSystemFont(ofSize: overlay.fontSize)
                : UIFont(name: overlay.fontFamily, size: overlay.fontSize)
                  ?? .boldSystemFont(ofSize: overlay.fontSize)
            
            Text(overlay.text)
                .font(Font(uiFont))
                .foregroundColor(overlay.color)
                .fixedSize()
                .padding(6)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.blue.opacity(0.6), lineWidth: 1)
                )
                .position(x: displayX, y: displayY)
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { val in
                            if !isDragging {
                                startNorm = overlay.position
                                isDragging = true
                            }
                            dragOffset = val.translation
                        }
                        .onEnded { val in
                            guard frame.width > 0, frame.height > 0 else {
                                dragOffset = .zero; isDragging = false; return
                            }
                            let newX = min(max(startNorm.x + val.translation.width / frame.width, 0), 1)
                            let newY = min(max(startNorm.y + val.translation.height / frame.height, 0), 1)
                            overlay.position = CGPoint(x: newX, y: newY)
                            overlay.capturedFrame = CGRect(origin: .zero, size: frame.size) // local size
                            dragOffset = .zero
                            isDragging = false
                        }
                )
        }
    }
}
// MARK: - Magnifier View

struct TextMagnifierView: View {
    let focalPoint: CGPoint
    var pageImage: UIImage?
    let overlayText: String
    let fontSize: CGFloat
    let textColor: Color

    private let magnifierSize: CGFloat = 120
    private let zoomScale: CGFloat      = 2.2

    var body: some View {
        ZStack {
            // ── Background: page ka zoomed portion ──
            if let img = pageImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(
                        width:  img.size.width  * zoomScale,
                        height: img.size.height * zoomScale
                    )
                    .offset(
                        x: -(focalPoint.x * zoomScale - magnifierSize / 2),
                        y: -(focalPoint.y * zoomScale - magnifierSize / 2)
                    )
                    .clipped()
            } else {
                Color.white
            }

            Text(overlayText)
                .font(.system(size: fontSize * zoomScale * 0.45, weight: .medium))
                .foregroundColor(textColor)

            crosshair

            Circle()
                .stroke(
                    LinearGradient(
                        colors: [.blue.opacity(0.8), .blue.opacity(0.4)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2.5
                )
        }
        .frame(width: magnifierSize, height: magnifierSize)
        .clipShape(Circle())
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.25), radius: 8, x: 0, y: 4)
        )
        .overlay(alignment: .bottom) {
            Triangle()
                .fill(Color.blue.opacity(0.7))
                .frame(width: 12, height: 8)
                .offset(y: 6)
        }
    }

    private var crosshair: some View {
        ZStack {
            Rectangle()
                .fill(Color.blue.opacity(0.6))
                .frame(width: 1, height: 16)
            Rectangle()
                .fill(Color.blue.opacity(0.6))
                .frame(width: 16, height: 1)
        }
    }
}

// MARK: - Triangle Shape (pointer ke liye)

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Shared Action Button Builder

private func actionBtn(
    icon:   String,
    label:  String,
    action: @escaping () -> Void
) -> some View {
    Button(action: action) {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.primary)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }
}

// MARK: - Main Bottom Bar

struct MainBottomBar: View {
    @ObservedObject var rvm:     ReviewScanViewModel
    let dismiss:  DismissAction
    let onRetake: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            actionBtn(icon: "arrow.counterclockwise", label: "Retake") {
                onRetake(); dismiss()
            }
            actionBtn(icon: "trash", label: "Delete") {
                onRetake(); dismiss()
            }
            actionBtn(icon: "slider.horizontal.3", label: "Edit") {
                withAnimation { rvm.bottomMode = .edit }
            }
            actionBtn(icon: "rotate.right", label: "Rotate") {
                rvm.rotateCurrent()
            }
            Spacer()
            doneButton {
                rvm.prepareForSave()
                rvm.showFolderPicker = true
            }
            .padding(.trailing, 16)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .top)
    }

    private func doneButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "checkmark")
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 60, height: 50)
                .background(rvm.accentColor)
                .cornerRadius(10)
        }
    }
}

// MARK: - Edit Bottom Bar

struct EditBottomBar: View {
    @ObservedObject var rvm:    ReviewScanViewModel
    let dismiss: DismissAction

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                actionBtn(icon: "crop",                label: "Crop")      { withAnimation { rvm.bottomMode = .crop } }
                actionBtn(icon: "circle.lefthalf.filled", label: "Color") { withAnimation { rvm.bottomMode = .color } }
                actionBtn(icon: "rotate.right",        label: "Rotate")   { rvm.rotateCurrent() }
                actionBtn(icon: "arrow.up.arrow.down", label: "Rearrange") {}
                actionBtn(icon: "pencil.tip",          label: "Draw") {
                    rvm.canvasView.drawing = rvm.pageDrawings[rvm.currentPage] ?? PKDrawing()
                    withAnimation { rvm.bottomMode = .draw }
                }
                actionBtn(icon: "textformat",          label: "Text") { withAnimation { rvm.bottomMode = .addText } }
                Spacer()
                Button {
                    rvm.prepareForSave()
                    withAnimation { rvm.bottomMode = .main }
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 60, height: 50)
                        .background(rvm.accentColor)
                        .cornerRadius(10)
                }
                .padding(.trailing, 16)
            }
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
    }
}

// MARK: - Draw Bottom Bar

struct DrawBottomBar: View {
    @ObservedObject var rvm: ReviewScanViewModel

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                actionBtn(icon: "xmark",             label: "Cancel") {
                    rvm.canvasView.drawing = PKDrawing()
                    withAnimation { rvm.bottomMode = .edit }
                }
                actionBtn(icon: "arrow.uturn.backward", label: "Undo") {
                    rvm.canvasView.undoManager?.undo()
                }
                actionBtn(icon: "arrow.uturn.forward",  label: "Redo") {
                    rvm.canvasView.undoManager?.redo()
                }
                actionBtn(icon: "trash", label: "Clear") {
                    rvm.canvasView.drawing = PKDrawing()
                }
                Spacer()
                gradientDoneButton {
                    rvm.mergeDrawingToImage()
                    withAnimation { rvm.bottomMode = .edit }
                }
                .padding(.trailing, 16)
            }
            .padding(.vertical, 10)
            .background(Color(.systemBackground))
        }
    }
}

// MARK: - Text Bottom Bar

struct TextBottomBar: View {
    @ObservedObject var rvm: ReviewScanViewModel

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                actionBtn(icon: "xmark",        label: "Close")    { withAnimation { rvm.bottomMode = .edit } }
                actionBtn(icon: "plus.circle",  label: "Add Text") { rvm.showTextInput = true }
                actionBtn(icon: "trash",        label: "Clear All") { rvm.textOverlays.removeAll() }
                Spacer()
                gradientDoneButton {
                    rvm.mergeTextToImage()
                    withAnimation { rvm.bottomMode = .edit }
                }
                .padding(.trailing, 16)
            }
            .padding(.vertical, 10)
            .background(Color(.systemBackground))
        }
        .alert("Add Text", isPresented: $rvm.showTextInput) {
            TextField("Type here...", text: $rvm.pendingText)
            Button("Add")    { rvm.addTextOverlay() }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Color Bottom Bar

struct ColorBottomBar: View {
    @ObservedObject var rvm:    ReviewScanViewModel
    let dismiss: DismissAction

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            filterScrollView
            applyAllButton
            Divider()
            secondaryActions
        }
    }

    private var filterScrollView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(FilterType.allCases, id: \.self) { f in
                    Button { rvm.filter = f } label: {
                        FilterThumbnailView(
                            filter:   f,
                            selected: rvm.filter == f,
                            preview:  rvm.previewImage(for: f),
                            accent:   rvm.accentColor
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private var applyAllButton: some View {
        Button { rvm.reprocessImages() } label: {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill").foregroundColor(.blue)
                Text("APPLY TO ALL PAGES")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.blue)
            }
        }
        .padding(.bottom, 8)
    }

    private var secondaryActions: some View {
        HStack(spacing: 0) {
            actionBtn(icon: "xmark",             label: "Close")     { withAnimation { rvm.bottomMode = .edit } }
            actionBtn(icon: "crop",              label: "Crop")      { withAnimation { rvm.bottomMode = .crop } }
            actionBtn(icon: "rotate.right",      label: "Rotate")    { rvm.rotateCurrent() }
            actionBtn(icon: "arrow.up.arrow.down", label: "Rearrange") {}
            Spacer()
            Button {
                rvm.prepareForSave()
                rvm.showFolderPicker = true
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 60, height: 50)
                    .background(rvm.accentColor)
                    .cornerRadius(10)
            }
            .padding(.trailing, 16)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }
}

// MARK: - Filter Thumbnail (extracted for clarity)

private struct FilterThumbnailView: View {
    let filter:   FilterType
    let selected: Bool
    let preview:  UIImage?
    let accent:   Color

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Group {
                    if let img = preview {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                    } else {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.gray.opacity(0.3))
                    }
                }
                .frame(width: 60, height: 76)
                .clipped()
                .cornerRadius(6)

                if selected {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.blue, lineWidth: 2.5)
                        .frame(width: 60, height: 76)

                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .padding(4)
                        .background(
                            LinearGradient(
                                colors: [accent, accent.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint:   .bottomTrailing
                            )
                        )
                        .clipShape(Circle())
                }
            }
            Text(filter.displayName)
                .font(.system(size: 11))
                .foregroundColor(selected ? .blue : .gray)
        }
    }
}

// MARK: - Crop Bottom Bar

struct CropBottomBar: View {
    @ObservedObject var rvm: ReviewScanViewModel
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                actionBtn(icon: "xmark",        label: "Close")       { withAnimation { rvm.bottomMode = .edit } }
                actionBtn(icon: "crop.rotate",  label: "Crop Free")   {}
                actionBtn(icon: "viewfinder",   label: "Auto-detect") {
                    rvm.cropRect = CGRect(x: 0.05, y: 0.05, width: 0.9, height: 0.9)
                }
                actionBtn(icon: "rotate.left",  label: "Left")  { rvm.rotateCurrent(left: true) }
                actionBtn(icon: "rotate.right", label: "Right")  { rvm.rotateCurrent() }
                Spacer()
                gradientDoneButton(label: "Save") {
                    rvm.applyCrop(imageViewSize: CGSize(
                        width:  rvm.imageFrame.width,
                        height: rvm.imageFrame.height
                    ))
                    withAnimation { rvm.bottomMode = .edit }
                }
                .padding(.trailing, 16)
            }
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
    }
}

// MARK: - Shared Gradient Done Button

private func gradientDoneButton(
    label:  String = "Done",
    action: @escaping () -> Void
) -> some View {
    Button(action: action) {
        Text(label)
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.white)
            .frame(width: 70, height: 44)
            .background(
                LinearGradient(
                    colors:     [.blue, .blue.opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint:   .bottomTrailing
                )
            )
            .cornerRadius(10)
    }
}
