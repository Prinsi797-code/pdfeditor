//
//  CropOverlayView.swift
//  scanner
//

import SwiftUI

struct CropOverlayView: View {

    @Binding var cropRect : CGRect
    let imageFrame        : CGRect

    @State private var startRect    : CGRect  = .zero
    @State private var isInitialized: Bool    = false
    @State private var overlayOrigin: CGPoint = .zero

    var body: some View {
        ZStack {
            dimmingLayer
            cropBorder
            gridLines
            cornerHandle(.topLeft)
            cornerHandle(.topRight)
            cornerHandle(.bottomLeft)
            cornerHandle(.bottomRight)
            edgeHandle(.top)
            edgeHandle(.bottom)
            edgeHandle(.left)
            edgeHandle(.right)
            centerHandle
        }
        .ignoresSafeArea()
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear      { overlayOrigin = geo.frame(in: .global).origin }
                    .onChange(of: geo.frame(in: .global).origin) { overlayOrigin = $0 }
            }
        )
        
        .onChange(of: imageFrame) { frame in
            guard frame.width > 0, frame.height > 0 else { return }
            isInitialized = true
            cropRect      = initialCrop(for: frame)
        }
        .onAppear {
            guard !isInitialized, imageFrame.width > 0, imageFrame.height > 0 else { return }
            isInitialized = true
            cropRect = initialCrop(for: imageFrame)
        }
    }

    // MARK: - Coordinate Helpers

    private var localCrop: CGRect {
        CGRect(
            x:      cropRect.minX - overlayOrigin.x,
            y:      cropRect.minY - overlayOrigin.y,
            width:  cropRect.width,
            height: cropRect.height
        )
    }

    private func initialCrop(for frame: CGRect) -> CGRect {
        CGRect(
            x:      frame.minX + frame.width  * 0.05,
            y:      frame.minY + frame.height * 0.05,
            width:  frame.width  * 0.9,
            height: frame.height * 0.9
        )
    }

    // MARK: - Dimming Layer

    private var dimmingLayer: some View {
        Color.black.opacity(0.5)
            .ignoresSafeArea()
            .mask(
                Rectangle()
                    .overlay(
                        Rectangle()
                            .frame(width: localCrop.width, height: localCrop.height)
                            .position(x: localCrop.midX, y: localCrop.midY)
                            .blendMode(.destinationOut)
                    )
            )
    }

    // MARK: - Crop Border

    private var cropBorder: some View {
        Rectangle()
            .stroke(Color.white, lineWidth: 1.5)
            .frame(width: localCrop.width, height: localCrop.height)
            .position(x: localCrop.midX, y: localCrop.midY)
    }

    // MARK: - Grid Lines

    private var gridLines: some View {
        ZStack {
            ForEach([CGFloat(1.0/3), 2.0/3], id: \.self) { f in
                Rectangle()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 0.5, height: localCrop.height)
                    .position(x: localCrop.minX + localCrop.width * f, y: localCrop.midY)
                Rectangle()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: localCrop.width, height: 0.5)
                    .position(x: localCrop.midX, y: localCrop.minY + localCrop.height * f)
            }
        }
    }

    // MARK: - Corner Handle

    @ViewBuilder
    private func cornerHandle(_ corner: CropCorner) -> some View {
        Circle()
            .fill(Color.white)
            .frame(width: 22, height: 22)
            .shadow(color: .black.opacity(0.4), radius: 3)
            .position(cornerLocalPos(corner))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if startRect == .zero { startRect = cropRect }
                        applyCornerDrag(corner: corner, drag: v.translation)
                    }
                    .onEnded { _ in startRect = .zero }
            )
    }

    // MARK: - Edge Handle

    @ViewBuilder
    private func edgeHandle(_ edge: CropEdge) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color.white)
            .frame(
                width:  (edge == .top || edge == .bottom) ? 44 : 8,
                height: (edge == .top || edge == .bottom) ? 8  : 44
            )
            .shadow(color: .black.opacity(0.4), radius: 3)
            .position(edgeLocalPos(edge))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if startRect == .zero { startRect = cropRect }
                        applyEdgeDrag(edge: edge, drag: v.translation)
                    }
                    .onEnded { _ in startRect = .zero }
            )
    }

    // MARK: - Center Handle

    private var centerHandle: some View {
        Rectangle()
            .fill(Color.white.opacity(0.001))
            .frame(
                width:  max(10, localCrop.width  - 48),
                height: max(10, localCrop.height - 48)
            )
            .position(x: localCrop.midX, y: localCrop.midY)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if startRect == .zero { startRect = cropRect }
                        let newX = (startRect.minX + v.translation.width)
                            .clamped(to: imageFrame.minX...(imageFrame.maxX - startRect.width))
                        let newY = (startRect.minY + v.translation.height)
                            .clamped(to: imageFrame.minY...(imageFrame.maxY - startRect.height))
                        cropRect = CGRect(x: newX, y: newY,
                                          width: startRect.width, height: startRect.height)
                    }
                    .onEnded { _ in startRect = .zero }
            )
    }

    // MARK: - Position Helpers

    private func cornerLocalPos(_ corner: CropCorner) -> CGPoint {
        switch corner {
        case .topLeft:     return CGPoint(x: localCrop.minX, y: localCrop.minY)
        case .topRight:    return CGPoint(x: localCrop.maxX, y: localCrop.minY)
        case .bottomLeft:  return CGPoint(x: localCrop.minX, y: localCrop.maxY)
        case .bottomRight: return CGPoint(x: localCrop.maxX, y: localCrop.maxY)
        }
    }

    private func edgeLocalPos(_ edge: CropEdge) -> CGPoint {
        switch edge {
        case .top:    return CGPoint(x: localCrop.midX, y: localCrop.minY)
        case .bottom: return CGPoint(x: localCrop.midX, y: localCrop.maxY)
        case .left:   return CGPoint(x: localCrop.minX, y: localCrop.midY)
        case .right:  return CGPoint(x: localCrop.maxX, y: localCrop.midY)
        }
    }

    // MARK: - Drag Logic

    private func applyCornerDrag(corner: CropCorner, drag: CGSize) {
        guard startRect != .zero else { return }
        let minSize: CGFloat = 60
        var r = startRect

        switch corner {
        case .topLeft:
            let newX = min(r.maxX - minSize, max(imageFrame.minX, r.minX + drag.width))
            let newY = min(r.maxY - minSize, max(imageFrame.minY, r.minY + drag.height))
            r = CGRect(x: newX, y: newY, width: r.maxX - newX, height: r.maxY - newY)
        case .topRight:
            let newW = max(minSize, min(imageFrame.maxX - r.minX, r.width  + drag.width))
            let newY = min(r.maxY - minSize, max(imageFrame.minY, r.minY + drag.height))
            r = CGRect(x: r.minX, y: newY, width: newW, height: r.maxY - newY)
        case .bottomLeft:
            let newX = min(r.maxX - minSize, max(imageFrame.minX, r.minX + drag.width))
            let newH = max(minSize, min(imageFrame.maxY - r.minY, r.height + drag.height))
            r = CGRect(x: newX, y: r.minY, width: r.maxX - newX, height: newH)
        case .bottomRight:
            let newW = max(minSize, min(imageFrame.maxX - r.minX, r.width  + drag.width))
            let newH = max(minSize, min(imageFrame.maxY - r.minY, r.height + drag.height))
            r = CGRect(x: r.minX, y: r.minY, width: newW, height: newH)
        }
        cropRect = r
    }

    private func applyEdgeDrag(edge: CropEdge, drag: CGSize) {
        guard startRect != .zero else { return }
        let minSize: CGFloat = 60
        var r = startRect

        switch edge {
        case .top:
            let newY = min(r.maxY - minSize, max(imageFrame.minY, r.minY + drag.height))
            r = CGRect(x: r.minX, y: newY, width: r.width, height: r.maxY - newY)
        case .bottom:
            let newH = max(minSize, min(imageFrame.maxY - r.minY, r.height + drag.height))
            r = CGRect(x: r.minX, y: r.minY, width: r.width, height: newH)
        case .left:
            let newX = min(r.maxX - minSize, max(imageFrame.minX, r.minX + drag.width))
            r = CGRect(x: newX, y: r.minY, width: r.maxX - newX, height: r.height)
        case .right:
            let newW = max(minSize, min(imageFrame.maxX - r.minX, r.width + drag.width))
            r = CGRect(x: r.minX, y: r.minY, width: newW, height: r.height)
        }
        cropRect = r
    }

    // MARK: - Enums

    enum CropCorner: CaseIterable { case topLeft, topRight, bottomLeft, bottomRight }
    enum CropEdge:   CaseIterable { case top, bottom, left, right }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
