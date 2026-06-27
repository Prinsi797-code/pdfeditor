//
//  OpenPDFView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import PDFKit
import PencilKit
import UniformTypeIdentifiers
import Combine

// MARK: - Highlight Drag View
struct HighlightDragView: View {
    @Binding var dragRect:  CGRect?
    @Binding var committed: [HighlightOverlay]
    var highlightColor:     Color
    var onCommit:           (CGRect) -> Void

    var body: some View {
        GeometryReader { _ in
            ZStack {
                ForEach(committed) { hl in
                    Rectangle()
                        .fill(hl.color.opacity(0.4))
                        .frame(width: hl.rect.width, height: hl.rect.height)
                        .position(x: hl.rect.midX, y: hl.rect.midY)
                        .allowsHitTesting(false)
                }
                if let rect = dragRect {
                    Rectangle()
                        .fill(highlightColor.opacity(0.4))
                        .overlay(Rectangle().stroke(highlightColor, lineWidth: 1.5))
                        .frame(width: max(rect.width, 1), height: max(rect.height, 1))
                        .position(x: rect.midX, y: rect.midY)
                        .allowsHitTesting(false)
                }
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 2, coordinateSpace: .local)
                            .onChanged { val in
                                let origin = CGPoint(
                                    x: min(val.location.x, val.startLocation.x),
                                    y: min(val.location.y, val.startLocation.y)
                                )
                                let size = CGSize(
                                    width:  abs(val.location.x - val.startLocation.x),
                                    height: abs(val.location.y - val.startLocation.y)
                                )
                                dragRect = CGRect(origin: origin, size: size)
                            }
                            .onEnded { _ in
                                if let rect = dragRect, rect.width > 4, rect.height > 4 {
                                    onCommit(rect)
                                }
                                dragRect = nil
                            }
                    )
            }
        }
    }
}

struct ShapePreviewRenderer: View {
    var shapeType: ShapeType
    var color: Color

    var body: some View {
        Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size)
            let path: Path

            switch shapeType {
            case .rectangle:
                path = Path(rect)

            case .square:
                let side = min(rect.width, rect.height)
                path = Path(CGRect(x: rect.minX, y: rect.minY, width: side, height: side))

            case .ellipse:
                path = Path(ellipseIn: rect)

            case .triangle:
                path = trianglePath(in: rect)

            case .diamond:
                path = diamondPath(in: rect)

            case .star:
                path = starPath(in: rect)

            case .heart:
                path = heartPath(in: rect)

            case .arrow:
                path = arrowPath(in: rect)

            case .polygon:
                path = hexagonPath(in: rect)

            case .cloud:
                path = cloudPath(in: rect)

            case .kite:
                path = kitePath(in: rect)

            case .line:
                path = linePath(in: rect)

            case .cube:
                path = cubePath(in: rect)

            case .trefoil:
                path = trefoilPath(in: rect)
            }

            ctx.stroke(path, with: .color(color), lineWidth: 2.0)
        }
    }

    private func trianglePath(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to:    CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }

    private func diamondPath(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to:    CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }

    private func starPath(in rect: CGRect) -> Path {
        let cx = rect.midX, cy = rect.midY
        let outerR = min(rect.width, rect.height) / 2
        let innerR = outerR * 0.42
        var p = Path()
        for i in 0..<10 {
            let angle = CGFloat(i) * .pi / 5 - .pi / 2
            let r = i.isMultiple(of: 2) ? outerR : innerR
            let pt = CGPoint(x: cx + r * cos(angle), y: cy + r * sin(angle))
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }

    private func heartPath(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let x = rect.minX,  y = rect.minY
        var p = Path()
        p.move(to: CGPoint(x: x + w * 0.50, y: y + h * 0.90))
        p.addCurve(
            to:       CGPoint(x: x,            y: y + h * 0.35),
            control1: CGPoint(x: x + w * 0.08, y: y + h * 0.80),
            control2: CGPoint(x: x,            y: y + h * 0.60)
        )
        p.addCurve(
            to:       CGPoint(x: x + w * 0.50, y: y + h * 0.22),
            control1: CGPoint(x: x,            y: y + h * 0.08),
            control2: CGPoint(x: x + w * 0.50, y: y + h * 0.28)
        )
        p.addCurve(
            to:       CGPoint(x: x + w,        y: y + h * 0.35),
            control1: CGPoint(x: x + w * 0.50, y: y + h * 0.28),
            control2: CGPoint(x: x + w,        y: y + h * 0.08)
        )
        p.addCurve(
            to:       CGPoint(x: x + w * 0.50, y: y + h * 0.90),
            control1: CGPoint(x: x + w,        y: y + h * 0.60),
            control2: CGPoint(x: x + w * 0.92, y: y + h * 0.80)
        )
        p.closeSubpath()
        return p
    }

    private func arrowPath(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let x = rect.minX,  y = rect.minY
        let shaftH = h * 0.36
        let sy1    = y + (h - shaftH) / 2
        let sy2    = sy1 + shaftH
        let neckX  = x + w * 0.60

        var p = Path()
        p.move(to:    CGPoint(x: x,     y: sy1))
        p.addLine(to: CGPoint(x: neckX, y: sy1))
        p.addLine(to: CGPoint(x: neckX, y: y))
        p.addLine(to: CGPoint(x: x + w, y: y + h * 0.50))
        p.addLine(to: CGPoint(x: neckX, y: y + h))
        p.addLine(to: CGPoint(x: neckX, y: sy2))
        p.addLine(to: CGPoint(x: x,     y: sy2))
        p.closeSubpath()
        return p
    }

    private func hexagonPath(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX, cy = rect.midY
        let r  = min(rect.width, rect.height) / 2
        for i in 0..<6 {
            let angle = (2 * CGFloat.pi * CGFloat(i) / 6) - .pi / 2
            let pt = CGPoint(x: cx + r * cos(angle), y: cy + r * sin(angle))
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }

    private func cloudPath(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let ox = rect.minX, oy = rect.minY
        p.addArc(center: CGPoint(x: ox + w * 0.20, y: oy + h * 0.68),
                 radius: h * 0.18, startAngle: .degrees(108), endAngle: .degrees(270), clockwise: false)
        p.addArc(center: CGPoint(x: ox + w * 0.33, y: oy + h * 0.45),
                 radius: h * 0.24, startAngle: .degrees(270), endAngle: .degrees(342), clockwise: false)
        p.addArc(center: CGPoint(x: ox + w * 0.52, y: oy + h * 0.32),
                 radius: h * 0.27, startAngle: .degrees(198), endAngle: .degrees(0),   clockwise: false)
        p.addArc(center: CGPoint(x: ox + w * 0.72, y: oy + h * 0.45),
                 radius: h * 0.21, startAngle: .degrees(180), endAngle: .degrees(279), clockwise: false)
        p.addArc(center: CGPoint(x: ox + w * 0.82, y: oy + h * 0.68),
                 radius: h * 0.16, startAngle: .degrees(279), endAngle: .degrees(0),   clockwise: false)
        p.addLine(to: CGPoint(x: ox + w * 0.18, y: oy + h * 0.84))
        p.closeSubpath()
        return p
    }

    private func kitePath(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to:    CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.42))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.42))
        p.closeSubpath()
        return p
    }

    private func linePath(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to:    CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }

    private func cubePath(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let x = rect.minX,  y = rect.minY
        let d = min(w, h) * 0.28

        let fTL = CGPoint(x: x,         y: y + d)
        let fTR = CGPoint(x: x + w - d, y: y + d)
        let fBL = CGPoint(x: x,         y: y + h)
        let fBR = CGPoint(x: x + w - d, y: y + h)
        let bTL = CGPoint(x: x + d,     y: y)
        let bTR = CGPoint(x: x + w,     y: y)
        let bBR = CGPoint(x: x + w,     y: y + h - d)

        var p = Path()
        // Front face
        p.move(to: fTL); p.addLine(to: fTR); p.addLine(to: fBR); p.addLine(to: fBL); p.closeSubpath()
        // Top face
        p.move(to: fTL); p.addLine(to: bTL); p.addLine(to: bTR); p.addLine(to: fTR); p.closeSubpath()
        // Right face
        p.move(to: fTR); p.addLine(to: bTR); p.addLine(to: bBR); p.addLine(to: fBR); p.closeSubpath()
        return p
    }

    private func trefoilPath(in rect: CGRect) -> Path {
        let cx = rect.midX, cy = rect.midY
        let r   = min(rect.width, rect.height) * 0.27
        let off = r * 0.85

        var p = Path()
        p.addEllipse(in: CGRect(x: cx - r,              y: cy - off - r,       width: r*2, height: r*2))
        p.addEllipse(in: CGRect(x: cx - off*0.87 - r,   y: cy + off*0.5 - r,   width: r*2, height: r*2))
        p.addEllipse(in: CGRect(x: cx + off*0.87 - r,   y: cy + off*0.5 - r,   width: r*2, height: r*2))
        return p
    }
}

// MARK: - Shape Drag View
struct ShapeDragView: View {
    @Binding var dragRect:  CGRect?
    @Binding var committed: [ShapeOverlay]
    var selectedShape:      ShapeType
    var selectedColor:      Color
    var onCommit:           (CGRect) -> Void

    var body: some View {
        GeometryReader { _ in
            ZStack {
                ForEach(committed) { shape in
                    ShapePreviewRenderer(shapeType: shape.shapeType, color: shape.color)
                        .frame(width: shape.rect.width, height: shape.rect.height)
                        .position(x: shape.rect.midX, y: shape.rect.midY)
                        .allowsHitTesting(false)
                }
                if let rect = dragRect {
                    ShapePreviewRenderer(shapeType: selectedShape, color: selectedColor)
                        .frame(width: max(rect.width, 1), height: max(rect.height, 1))
                        .position(x: rect.midX, y: rect.midY)
                        .allowsHitTesting(false)
                }
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 2, coordinateSpace: .local)
                            .onChanged { val in
                                let origin = CGPoint(
                                    x: min(val.location.x, val.startLocation.x),
                                    y: min(val.location.y, val.startLocation.y)
                                )
                                let size = CGSize(
                                    width:  abs(val.location.x - val.startLocation.x),
                                    height: abs(val.location.y - val.startLocation.y)
                                )
                                dragRect = CGRect(origin: origin, size: size)
                            }
                            .onEnded { _ in
                                if let rect = dragRect, rect.width > 4, rect.height > 4 {
                                    onCommit(rect)
                                }
                                dragRect = nil
                            }
                    )
            }
        }
    }
}

// MARK: - Shape Picker Popup
struct ShapePickerPopup: View {
    @Binding var selectedShape: ShapeType
    var onSelect: (ShapeType) -> Void
    
    private let rows: [[ShapeType]] = [
        [.rectangle, .square, .ellipse, .triangle, .diamond, .star, .heart],
        [.arrow, .cloud, .polygon, .kite, .line, .cube, .trefoil]
    ]

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.secondary.opacity(0.35))
                .frame(width: 36, height: 4)
                .padding(.top, 8)
                .padding(.bottom, 4)

            Text("Choose Shape")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.bottom, 10)

            ForEach(rows, id: \.first?.id) { row in
                HStack(spacing: 0) {
                    ForEach(row) { shape in
                        Button { onSelect(shape) } label: {
                            shapeCell(shape)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 8)
            }
            .padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
        .cornerRadius(20, corners: [.topLeft, .topRight])
        .shadow(color: .black.opacity(0.12), radius: 12, y: -4)
    }

    @ViewBuilder
    private func shapeCell(_ shape: ShapeType) -> some View {
        let isSelected = selectedShape == shape
        VStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.blue.opacity(0.12) : Color(.systemGray6))
                    .frame(width: 46, height: 46)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                    )
                ShapePreviewRenderer(shapeType: shape,
                                     color: isSelected ? .blue : Color(.label))
                    .frame(width: 26, height: 26)
            }
            Text(shape.rawValue)
                .font(.system(size: 9.5))
                .foregroundColor(isSelected ? .blue : .secondary)
                .lineLimit(1)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Comment Pin View
struct CommentPinView: View {
    var overlay: CommentOverlay
    var onTap:   () -> Void

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.orange)
                .frame(width: 30, height: 30)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
            Image(systemName: "message.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
        }
        .position(x: overlay.position.x, y: overlay.position.y)
        .onTapGesture { onTap() }
    }
}

// MARK: - Pin Triangle Shape
struct PinTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Corner Radius Helper
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Main View
struct OpenPDFView: View {

    // MARK: - ViewModels
    @StateObject private var viewModel = OpenPDFViewModel()
    @StateObject private var editVM    = PDFEditViewModel()
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var vm:       DocScannerViewModel
    @EnvironmentObject var settings: SettingsModel
    @State private var textModeBarHeight: CGFloat = 0
    @State private var stabilizedBarHeight: CGFloat = 0

    // MARK: - Local State
    @State private var showFilePicker        = false
    @State private var showFolderPicker      = false
    @State private var showSecureSheet       = false
    @State private var selectedFolder:  DocFolder? = nil
    @State private var saveDocName:     String     = "Scanned Document"

    // MARK: - Body
    var body: some View {
        VStack(spacing: 0) {
            if let doc = viewModel.pdfDocument {
                pdfEditArea(doc: doc)
            } else {
                emptyState
            }
        }
        .navigationTitle("Open PDF")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    dismiss()
                } label: {
                    HStack() {
                        Image(systemName: "chevron.left")
                            .fontWeight(.semibold)
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { viewModel.isPickerPresented = true
                } label: {
                    Image(systemName: "plus").fontWeight(.semibold)
                }
            }
        }
        .interactiveDismissDisabled(true)
        .sheet(isPresented: $showFilePicker) {
            DocumentPickerView(contentTypes: [.pdf]) { url in
                viewModel.loadPDF(url: url)
            }
        }
        .sheet(isPresented: $editVM.showShareSheet) {
            if let url = editVM.exportedURL {
                ShareSheet(items: [url])
            }
        }
        .sheet(isPresented: $showFolderPicker) {
            FolderPickerView(
                folders:        vm.folders,
                selectedFolder: $selectedFolder,
                docName:        $saveDocName
            ) { folder in
                selectedFolder = folder
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showSecureSheet = true
                }
            }
        }
        .sheet(isPresented: $showSecureSheet) {
            SecureDocumentSheet(docName: saveDocName) { password in
                guard let folder = selectedFolder else { return }
                savePDFToFolder(folder: folder, password: password)
                showSecureSheet = false
            }
            .environmentObject(settings)
        }
    }

    // MARK: - PDF Edit Area
    @ViewBuilder
    private func pdfEditArea(doc: PDFDocument) -> some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            VStack(spacing: 0) {
                pageHeader
                pageContentArea
                dotPageIndicator
                pdfBottomBar
                    .frame(minHeight: stabilizedBarHeight)
                    .background(
                        GeometryReader { geo in
                            Color.clear
                                .onAppear {
                                    let h = geo.size.height
                                    print("📏 BottomBar height: \(h) | mode=\(editVM.editMode)")
                                    if h > stabilizedBarHeight {
                                        stabilizedBarHeight = h
                                    }
                                }
                                .onChange(of: geo.size.height) { h in
                                    print("📏 BottomBar height CHANGED: \(h) | mode=\(editVM.editMode)")
                                    if h > stabilizedBarHeight {
                                        stabilizedBarHeight = h
                                    }
                                }
                        }
                    )
            }

            if editVM.showShapePickerPopup {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring()) { editVM.showShapePickerPopup = false }
                    }

                VStack {
                    Spacer()
                    ShapePickerPopup(selectedShape: $editVM.selectedShapeType) { chosen in
                        editVM.selectedShapeType = chosen
                        withAnimation(.spring()) { editVM.showShapePickerPopup = false }
                        withAnimation { editVM.editMode = .shape }
                    }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: editVM.showShapePickerPopup)
                .zIndex(10)
            }
        }
        .onChange(of: viewModel.currentPage) { _, newPage in
            editVM.handlePageChange(to: newPage)
        }
        .onChange(of: viewModel.pdfDocument) { _, newDoc in
            guard let newDoc else { return }
            editVM.reset()
            editVM.renderPDFToImages(doc: newDoc)
        }
        .onAppear {
            if editVM.pageImages.isEmpty, let doc = viewModel.pdfDocument {
                editVM.renderPDFToImages(doc: doc)
            }
        }
        .alert("Add Text", isPresented: $editVM.showTextInput) {
            TextField("Type here...", text: $editVM.pendingText)
            Button("Add")                   { editVM.addTextOverlay() }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Add Comment", isPresented: $editVM.showCommentInput) {
            TextField("Write comment...", text: $editVM.pendingComment)
            Button("Add")                   { editVM.addCommentOverlay() }
            Button("Cancel", role: .cancel) { editVM.pendingComment = "" }
        }
        .sheet(isPresented: $editVM.showCommentSheet, onDismiss: {
            editVM.expandedCommentID = nil
        }) {
            if let id = editVM.expandedCommentID,
               let comment = editVM.commentOverlays.first(where: { $0.id == id }) {
                CommentSheetContent(
                    comment: comment,
                    onDelete: {
                        editVM.commentOverlays.removeAll { $0.id == id }
                        editVM.expandedCommentID = nil
                        editVM.showCommentSheet  = false
                    },
                    onClose: {
                        editVM.expandedCommentID = nil
                        editVM.showCommentSheet  = false
                    }
                )
                .presentationDetents([.height(220), .medium])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(20)
            }
        }
    }

    // MARK: - Comment Sheet Content
    struct CommentSheetContent: View {
        var comment:  CommentOverlay
        var onDelete: () -> Void
        var onClose:  () -> Void

        var body: some View {
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "message.fill").foregroundColor(.orange)
                    Text("Comment").font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Button(action: onDelete) {
                        Image(systemName: "trash").foregroundColor(.red)
                    }
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 20))
                    }
                    .padding(.leading, 8)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                Divider().padding(.top, 12)

                ScrollView {
                    Text(comment.text)
                        .font(.system(size: 15))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
                Spacer()
            }
        }
    }

    // MARK: - Page Header
    private var pageHeader: some View {
        HStack {
            if [.draw, .addText, .highlight, .comment, .edit, .crop, .color, .shape].contains(editVM.editMode) {
                Button { handleUndo() } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.primary)
                }
                .frame(width: 36)
            } else {
                Text("Page \(viewModel.currentPage + 1) of \(viewModel.totalPages)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if [.draw, .addText, .highlight, .comment, .edit, .crop, .color, .shape].contains(editVM.editMode) {
                Text("Page \(viewModel.currentPage + 1) of \(viewModel.totalPages)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if [.draw, .addText, .highlight, .comment, .edit, .crop, .color, .shape].contains(editVM.editMode) {
                Button { handleDone() } label: {
                    Text("Done")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.blue)
                }
            } else {
                Button("Open Another") { showFilePicker = true }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.blue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .bottom)
    }

    private func handleUndo() {
        switch editVM.editMode {
        case .draw:
            editVM.canvasView.undoManager?.undo()
        case .highlight:
            if !editVM.highlightOverlays.isEmpty { editVM.highlightOverlays.removeLast() }
        case .comment:
            if !editVM.commentOverlays.isEmpty { editVM.commentOverlays.removeLast() }
        case .addText:
            if !editVM.textOverlays.isEmpty { editVM.textOverlays.removeLast() }
        case .shape:
            if !editVM.shapeOverlays.isEmpty { editVM.shapeOverlays.removeLast() }
        default:
            break
        }
    }

    private func handleDone() {
        switch editVM.editMode {
        case .draw:
            editVM.mergeDrawingToImage(pageIndex: viewModel.currentPage)
            withAnimation { editVM.editMode = .edit }
        case .addText:
            editVM.mergeFrame = editVM.imageFrame
            editVM.mergeTextToImage(pageIndex: viewModel.currentPage)
            editVM.editMode = .edit
        case .highlight:
            editVM.mergeHighlightsToImage(pageIndex: viewModel.currentPage)
            withAnimation { editVM.editMode = .edit }
        case .comment:
            editVM.mergeCommentsToImage(pageIndex: viewModel.currentPage)
            withAnimation { editVM.editMode = .edit }
        case .shape:
            editVM.mergeShapesToImage(pageIndex: viewModel.currentPage)
            withAnimation { editVM.editMode = .edit }
        case .crop:
            editVM.applyCrop(pageIndex: viewModel.currentPage)
            withAnimation { editVM.editMode = .edit }
        case .color:
            withAnimation { editVM.editMode = .edit }
        case .edit:
            withAnimation { editVM.editMode = .main }
        default:
            withAnimation { editVM.editMode = .main }
        }
    }

    // MARK: - Page Content Area
    private var pageContentArea: some View {
        ZStack {
            if editVM.pageImages.isEmpty {
                if let doc = viewModel.pdfDocument {
                    PDFKitView(document: doc).ignoresSafeArea(edges: .bottom)
                }
            } else {
                TabView(selection: $viewModel.currentPage) {
                    ForEach(editVM.pageImages.indices, id: \.self) { i in
                        Image(uiImage: editVM.pageImages[i])
                            .resizable()
                            .scaledToFit()
                            .overlay(canvasOverlay(for: i))
                            .overlay(highlightOverlay(for: i))
                            .overlay(shapeOverlay(for: i))
                            .overlay(commentOverlay(for: i))
                            .overlay(frameCaptureActual)
                            .padding(16)
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                if editVM.editMode == .crop {
                    CropOverlayView(cropRect: $editVM.cropRect, imageFrame: editVM.imageFrame)
                }

                ForEach($editVM.textOverlays) { $overlay in
                    DraggableTextView(
                        overlay:    $overlay
//                        imageFrame: editVM.imageFrame
                    )
                }
            }

            if editVM.isProcessing {
                Color.black.opacity(0.3).ignoresSafeArea()
                ProgressView("Processing...")
                    .padding(20)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .coordinateSpace(name: "pdfCanvas")
    }

    // MARK: - Canvas Overlay
    @ViewBuilder
    private func canvasOverlay(for index: Int) -> some View {
        if editVM.editMode == .draw && viewModel.currentPage == index {
            PKCanvasRepresentable(
                canvasView: Binding(
                    get: { editVM.canvasView },
                    set: { editVM.canvasView = $0 }
                ),
                toolPicker: editVM.toolPicker
            )
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { editVM.canvasSize = geo.size }
                        .onChange(of: geo.size) { _ in editVM.canvasSize = geo.size }
                }
            )
        }
    }

    // MARK: - Highlight Overlay
    @ViewBuilder
    private func highlightOverlay(for index: Int) -> some View {
        if editVM.editMode == .highlight && viewModel.currentPage == index {
            HighlightDragView(
                dragRect:  $editVM.highlightDragRect,
                committed: $editVM.highlightOverlays,
                highlightColor: editVM.selectedHighlightColor
            ) { rect in
                editVM.commitHighlight(rect: rect)
            }
        }
    }

    // MARK: - Shape Overlay
    @ViewBuilder
    private func shapeOverlay(for index: Int) -> some View {
        if editVM.editMode == .shape && viewModel.currentPage == index {
            ShapeDragView(
                dragRect:      $editVM.shapeDragRect,
                committed:     $editVM.shapeOverlays,
                selectedShape: editVM.selectedShapeType,
                selectedColor: editVM.selectedShapeColor
            ) { rect in
                editVM.commitShape(rect: rect)
            }
        }
    }

    // MARK: - Comment Overlay
    @ViewBuilder
    private func commentOverlay(for index: Int) -> some View {
        if viewModel.currentPage == index &&
           (editVM.editMode == .comment || editVM.editMode == .main || editVM.editMode == .edit) {
            ZStack {
                if editVM.editMode == .comment {
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                                .onEnded { val in
                                    guard !editVM.showCommentSheet else { return }
                                    editVM.pendingCommentPosition = val.location
                                    editVM.showCommentInput = true
                                }
                        )
                }
                ForEach(editVM.commentOverlays) { comment in
                    CommentPinView(overlay: comment) {
                        editVM.expandedCommentID = comment.id
                        editVM.showCommentSheet  = true
                    }
                }
            }
        }
    }

    // MARK: - Frame Capture
    private var frameCaptureActual: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear {
                    let f = geo.frame(in: .named("pdfCanvas"))
                    editVM.imageFrame     = f
                    editVM.imageLocalSize = geo.size
                }
                .onChange(of: geo.frame(in: .named("pdfCanvas"))) { newFrame in
                    editVM.imageFrame     = newFrame
                    editVM.imageLocalSize = newFrame.size
                }
        }
    }
    
    // MARK: - Dot Page Indicator
    @ViewBuilder
    private var dotPageIndicator: some View {
        if viewModel.totalPages > 1 {
            HStack(spacing: 6) {
                ForEach(0..<viewModel.totalPages, id: \.self) { i in
                    Circle()
                        .fill(i == viewModel.currentPage ? Color.blue : Color.gray.opacity(0.4))
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.bottom, 4)
        }
    }

    // MARK: - Bottom Bar Router
    @ViewBuilder
    private var pdfBottomBar: some View {
        switch editVM.editMode {
        case .main:      pdfMainBar
        case .edit:      pdfEditBar
        case .color:     pdfColorBar
        case .crop:      pdfCropBar
        case .draw:      pdfDrawBar
        case .addText:   pdfTextBar
        case .highlight: pdfHighlightBar
        case .comment:   pdfCommentBar
        case .shape:     pdfShapeBar
        }
    }

    // MARK: - Main Bar
    private var pdfMainBar: some View {
        HStack(spacing: 0) {
            actionBtn(icon: "folder.fill",         label: "Open")   { showFilePicker = true }
                .frame(width: 72)
            actionBtn(icon: "slider.horizontal.3", label: "Edit") {
                if editVM.pageImages.isEmpty, let doc = viewModel.pdfDocument {
                    editVM.renderPDFToImages(doc: doc)
                }
                withAnimation { editVM.editMode = .edit }
            }
            .frame(width: 72)
            actionBtn(icon: "rotate.right", label: "Rotate") {
                if editVM.pageImages.isEmpty, let doc = viewModel.pdfDocument {
                    editVM.renderPDFToImages(doc: doc) {
                        editVM.rotateCurrent(pageIndex: viewModel.currentPage)
                    }
                } else {
                    editVM.rotateCurrent(pageIndex: viewModel.currentPage)
                }
            }
            .frame(width: 72)

            Spacer()

            actionBtn(icon: "square.and.arrow.down", label: "Save") {
                if let url = viewModel.pdfURL {
                    saveDocName = url.deletingPathExtension().lastPathComponent
                }
                showFolderPicker = true
            }
            .frame(width: 72)

            downloadBtn { editVM.exportEditedPDF() }
                .padding(.trailing, 16)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .top)
    }

    // MARK: - Save PDF to App Folder
    private func savePDFToFolder(folder: DocFolder, password: String?) {
        guard !editVM.pageImages.isEmpty else { return }

        let newPDF = PDFDocument()
        for (i, img) in editVM.pageImages.enumerated() {
            if let page = PDFPage(image: img) {
                newPDF.insert(page, at: i)
            }
        }

        var pdfData: Data?
        if let pass = password, !pass.isEmpty {
            let options: [PDFDocumentWriteOption: Any] = [
                .userPasswordOption:  pass,
                .ownerPasswordOption: pass
            ]
            pdfData = newPDF.dataRepresentation(options: options)
        } else {
            pdfData = newPDF.dataRepresentation()
        }

        guard let data = pdfData else { return }

        let fileName = saveDocName.isEmpty ? "Document" : saveDocName
        let docsDir  = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL  = docsDir.appendingPathComponent("\(fileName).pdf")

        do {
            try data.write(to: fileURL)
        } catch {
            print("Save error: \(error)")
            return
        }

        let docID = UUID()
        if let pass = password, !pass.isEmpty {
            PasswordManager.save(pass, docID: docID.uuidString)
        }

        let imageDataArray: [Data] = editVM.pageImages.compactMap {
            $0.jpegData(compressionQuality: 0.85)
        }

        guard let fi = vm.folders.firstIndex(where: { $0.id == folder.id }) else { return }

        let doc = ScannedDocument(
            id:             docID,
            name:           fileName,
            pageCount:      editVM.pageImages.count,
            filterType:     .original,
            imageDataArray: imageDataArray
        )

        DispatchQueue.main.async {
            vm.folders[fi].documents.append(doc)
            vm.saveFolders()
        }
    }

    private func downloadBtn(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.blue)
                Text("Export")
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }

    // MARK: - Edit Bar
    private var pdfEditBar: some View {
        VStack(spacing: 0) {
            Divider()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    actionBtn(icon: "crop",                   label: "Crop")   { withAnimation { editVM.editMode = .crop } }
                        .frame(width: 66)
                    actionBtn(icon: "circle.lefthalf.filled", label: "Color")  { withAnimation { editVM.editMode = .color } }
                        .frame(width: 66)
                    actionBtn(icon: "rotate.right",           label: "Rotate") { editVM.rotateCurrent(pageIndex: viewModel.currentPage) }
                        .frame(width: 66)
                    actionBtn(icon: "pencil.tip",             label: "Draw") {
                        editVM.canvasView.drawing = editVM.pageDrawings[viewModel.currentPage] ?? PKDrawing()
                        withAnimation { editVM.editMode = .draw }
                    }
                    .frame(width: 66)
                    actionBtn(icon: "textformat", label: "Text") { withAnimation { editVM.editMode = .addText } }
                        .frame(width: 66)

                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            editVM.showShapePickerPopup = true
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: editVM.editMode == .shape
                                  ? editVM.selectedShapeType.iconName
                                  : "pentagon")
                                .font(.system(size: 20))
                                .foregroundColor(editVM.editMode == .shape ? .blue : .primary)
                            Text("Shape")
                                .font(.system(size: 11))
                                .foregroundColor(editVM.editMode == .shape ? .blue : .gray)
                        }
                        .frame(width: 66)
                        .padding(.vertical, 6)
                    }

                    actionBtn(icon: "highlighter",      label: "Highlight") { withAnimation { editVM.editMode = .highlight } }
                        .frame(width: 66)
                    actionBtn(icon: "bubble.left.fill", label: "Comment")   { withAnimation { editVM.editMode = .comment } }
                        .frame(width: 66)
                }
                .padding(.horizontal, 8)
            }
            .padding(.bottom, 12)
            .background(Color(.systemBackground))
        }
        .frame(minHeight: textModeBarHeight)
        .background(Color(.systemBackground))
    }

    // MARK: - Color Bar
    private var pdfColorBar: some View {
        VStack(spacing: 0) {
            Divider()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(FilterType.allCases, id: \.self) { f in
                        Button {
                            editVM.currentFilter = f
                            editVM.applyFilterToCurrentPage(pageIndex: viewModel.currentPage)
                        } label: {
                            VStack(spacing: 6) {
                                ZStack {
                                    Group {
                                        if let img = editVM.filterPreview(for: f, pageIndex: viewModel.currentPage) {
                                            Image(uiImage: img).resizable().scaledToFill()
                                        } else {
                                            RoundedRectangle(cornerRadius: 6).fill(Color.gray.opacity(0.3))
                                        }
                                    }
                                    .frame(width: 60, height: 76).clipped().cornerRadius(6)

                                    if editVM.currentFilter == f {
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(Color.blue, lineWidth: 2.5)
                                            .frame(width: 60, height: 76)
                                    }
                                }
                                Text(f.displayName)
                                    .font(.system(size: 11))
                                    .foregroundColor(editVM.currentFilter == f ? .blue : .gray)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
            HStack(spacing: 0) {
                actionBtn(icon: "xmark",        label: "Close")  { withAnimation { editVM.editMode = .edit } }
                actionBtn(icon: "crop",         label: "Crop")   { withAnimation { editVM.editMode = .crop } }
                actionBtn(icon: "rotate.right", label: "Rotate") { editVM.rotateCurrent(pageIndex: viewModel.currentPage) }
                Spacer()
                doneBtn { withAnimation { editVM.editMode = .main } }.padding(.trailing, 16)
            }
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
    }

    // MARK: - Crop Bar
    private var pdfCropBar: some View {
        HStack(spacing: 0) {
            actionBtn(icon: "xmark",       label: "Cancel") { withAnimation { editVM.editMode = .edit } }
            actionBtn(icon: "viewfinder",  label: "Auto") {
                let f = editVM.imageFrame
                editVM.cropRect = CGRect(
                    x:      f.minX + f.width  * 0.05,
                    y:      f.minY + f.height * 0.05,
                    width:  f.width  * 0.9,
                    height: f.height * 0.9
                )
            }
            actionBtn(icon: "rotate.left",  label: "Left")  { editVM.rotateCurrent(pageIndex: viewModel.currentPage, left: true) }
            actionBtn(icon: "rotate.right", label: "Right") { editVM.rotateCurrent(pageIndex: viewModel.currentPage) }
            Spacer()
            doneBtn(label: "Save") {
                editVM.applyCrop(pageIndex: viewModel.currentPage)
                withAnimation { editVM.editMode = .edit }
            }
            .padding(.trailing, 16)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .top)
    }

    // MARK: - Draw Bar
    private var pdfDrawBar: some View {
        HStack(spacing: 0) {
            actionBtn(icon: "trash", label: "Clear") {
                editVM.canvasView.drawing = PKDrawing()
            }
            Spacer()
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .top)
    }

    // MARK: - Text Bar
    private var pdfTextBar: some View {
        VStack(spacing: 0) {
            Divider()

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(availableFonts, id: \.self) { family in
                        let isSelected = editVM.selectedFontFamily == family
                        Button {
                            editVM.selectedFontFamily = family
                        } label: {
                            Text(family == "System" ? "Default" : family)
                                .font(family == "System"
                                      ? .system(size: 13, weight: isSelected ? .semibold : .regular)
                                      : .custom(family, size: 13))
                                .foregroundColor(isSelected ? .white : .primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(isSelected ? Color.blue : Color(.systemGray5)))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }

            Divider()

            HStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        Image(systemName: "textformat.size")
                            .font(.system(size: 15))
                            .foregroundColor(.secondary)
                            .padding(.leading, 12)

                        Slider(value: $editVM.selectedTextSize, in: 8...72, step: 1)
                            .tint(.blue)
                            .frame(width: 110)

                        Text("\(Int(editVM.selectedTextSize))pt")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.blue)
                            .frame(width: 32)

                        Rectangle()
                            .fill(Color(.separator))
                            .frame(width: 1, height: 24)

                        ColorPicker("", selection: $editVM.selectedTextColor, supportsOpacity: false)
                            .labelsHidden()
                            .frame(width: 30, height: 30)

                        ForEach(textColors, id: \.self) { color in
                            Button {
                                editVM.selectedTextColor = color
                            } label: {
                                Circle()
                                    .fill(color)
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary.opacity(0.5),
                                                    lineWidth: editVM.selectedTextColor == color ? 2.5 : 0)
                                            .padding(2)
                                    )
                            }
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.trailing, 8)
                }

                HStack(spacing: 8) {
                    Rectangle()
                        .fill(Color(.separator))
                        .frame(width: 1, height: 28)

                    Button {
                        editVM.showTextInput = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.blue)
                    }

                    Button {
                        editVM.textOverlays.removeAll()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 20))
                            .foregroundColor(.red)
                    }
                }
                .padding(.trailing, 12)
            }
            .background(Color(.systemBackground))
        }
        .background(
            GeometryReader { geo in
                Color.clear.onAppear {
                    textModeBarHeight = geo.size.height
                    print("📏 pdfTextBar height measured: \(geo.size.height)")
                }
            }
        )
    }

    private let availableFonts: [String] = [
        "System",
        "Georgia",
        "TimesNewRomanPSMT",
        "Helvetica",
        "Courier",
        "AvenirNext-Regular",
        "Futura-Medium",
        "GillSans",
        "AmericanTypewriter",
        "Noteworthy-Light",
        "Chalkboard SE Regular",
        "Zapfino"
    ]

    private let textColors: [Color] = [.black, .white, .red, .blue, .green, .orange]

    // MARK: - Highlight Bar
    private var pdfHighlightBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 10) {
                Text("Color")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .padding(.leading, 16)

                ColorPicker("", selection: $editVM.selectedHighlightColor, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 32, height: 32)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.secondary.opacity(0.35), lineWidth: 1)
                            .frame(width: 34, height: 34)
                            .allowsHitTesting(false)
                    )

                ForEach(highlightColors, id: \.self) { color in
                    Button {
                        editVM.selectedHighlightColor = color
                    } label: {
                        Circle()
                            .fill(color)
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary.opacity(0.4),
                                            lineWidth: editVM.selectedHighlightColor == color ? 2.5 : 0)
                                    .padding(2)
                            )
                    }
                }

                Spacer()

                actionBtn(icon: "trash", label: "Clear All") {
                    editVM.highlightOverlays.removeAll()
                }
                .frame(width: 72)
            }
            .padding(.vertical, 10)
            .background(Color(.systemBackground))
        }
    }

    private let highlightColors: [Color] = [.yellow, .green, .cyan, Color.pink, .orange]

    // MARK: - Shape Bar
    private var pdfShapeBar: some View {
        VStack(spacing: 0) {
            Divider()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ShapeType.allCases) { shape in
                        Button { editVM.selectedShapeType = shape } label: {
                            let isSelected = editVM.selectedShapeType == shape
                            VStack(spacing: 5) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(isSelected ? Color.blue.opacity(0.12) : Color(.systemGray6))
                                        .frame(width: 48, height: 48)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                                        )
                                    ShapePreviewRenderer(
                                        shapeType: shape,
                                        color: isSelected ? .blue : Color(.label)
                                    )
                                    .frame(width: 26, height: 26)
                                }
                                Text(shape.rawValue)
                                    .font(.system(size: 9.5))
                                    .foregroundColor(isSelected ? .blue : .secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 6)
            }

            // Color picker row
            HStack(spacing: 10) {
                ColorPicker("", selection: $editVM.selectedShapeColor, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 32, height: 32)
                    .padding(.leading, 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.secondary.opacity(0.35), lineWidth: 1)
                            .frame(width: 34, height: 34)
                            .padding(.leading, 15)
                            .allowsHitTesting(false)
                    )

                ForEach(shapeColors, id: \.self) { color in
                    Button { editVM.selectedShapeColor = color } label: {
                        Circle()
                            .fill(color)
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle()
                                    .stroke(
                                        editVM.selectedShapeColor == color
                                            ? Color.primary.opacity(0.6)
                                            : Color.clear,
                                        lineWidth: 2.5
                                    )
                                    .padding(2)
                            )
                            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    }
                }

                Spacer()

                actionBtn(icon: "trash", label: "Clear All") {
                    editVM.shapeOverlays.removeAll()
                }
                .frame(width: 72)
            }
            .padding(.vertical, 8)
            .background(Color(.systemBackground))
        }
    }

    private let shapeColors: [Color] = [.blue, .red, .green, .orange, .purple, Color(.label)]

    // MARK: - Comment Bar
    private var pdfCommentBar: some View {
        HStack(spacing: 0) {
            actionBtn(icon: "plus.bubble.fill", label: "Add") {
                editVM.pendingCommentPosition = CGPoint(
                    x: editVM.imageFrame.width  / 2,
                    y: editVM.imageFrame.height / 2
                )
                editVM.showCommentInput = true
            }
            actionBtn(icon: "trash", label: "Clear All") {
                editVM.commentOverlays.removeAll()
                editVM.expandedCommentID = nil
            }
            Spacer()
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .top)
    }

    // MARK: - Empty State
    private var emptyState: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()
            VStack {
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(.systemBackground))
                        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                        .overlay(AnimatedGradientBorder.default.clipShape(RoundedRectangle(cornerRadius: 24)))
                    VStack(spacing: 20) {
                        ZStack {
                            Circle().fill(Color.blue.opacity(0.1)).frame(width: 90, height: 90)
                            Image(systemName: "doc.fill").font(.system(size: 40)).foregroundColor(.blue)
                        }
                        VStack(spacing: 6) {
                            Text("Open a PDF").font(.title3).fontWeight(.semibold)
                            Text("Tap below to select a PDF").font(.subheadline).foregroundColor(.secondary)
                        }
                        Button { showFilePicker = true } label: {
                            HStack {
                                Image(systemName: "folder.fill")
                                Text("Browse PDF").fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 28).padding(.vertical, 12)
                            .background(Color.blue)
                            .cornerRadius(12)
                        }
                    }
                    .padding(24)
                }
                .frame(width: 320, height: 300)
                Spacer()
            }
        }
    }

    // MARK: - Reusable Button Helpers
    private func actionBtn(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 20)).foregroundColor(.primary)
                Text(label).font(.system(size: 11)).foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }

    private func doneBtn(label: String = "Done", action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).fontWeight(.semibold).foregroundColor(.blue)
        }
    }
}
