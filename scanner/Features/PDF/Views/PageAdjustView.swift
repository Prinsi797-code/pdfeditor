//
//  PageAdjustView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import PDFKit
import UniformTypeIdentifiers
import Combine

struct PageAdjustView: View {
    
    // MARK: - ViewModel
    @StateObject private var viewModel = PageAdjustViewModel()
    @StateObject private var interLoader = InterstitialAdLoader()
    @Environment(\.dismiss) private var dismiss
    @State private var didAppear = false
    
    // MARK: - Local State
    @State private var alertMessage = ""
    @State private var showAlert    = false

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                filePickerCard

                if viewModel.pdfDocument != nil {
                    reorderCard
                    deleteCard
                    rotateCard
                    applyButton
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .navigationTitle("PDF Page Adjustment")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    ScreenInterAd.pdfToolsMore.handleBack(using: interLoader, dismiss: dismiss)
                } label: {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            guard !didAppear else { return }
            didAppear = true
            AnalyticsManager.shared.logScreen("page_adjust_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $viewModel.isPickerPresented) {
            DocumentPickerView(contentTypes: [.pdf]) { url in
                viewModel.loadPDF(url: url)
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let url = viewModel.outputURL {
                ShareSheet(items: [url])
            }
        }
        .alert(alertMessage, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        }
        .overlay {
            if viewModel.isProcessing {
                LoadingOverlay(message: "Adjusting pages…")
            }
        }
    }

    // MARK: - File Picker Card

    private var filePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select PDF", systemImage: "doc.fill")
                .font(.headline)
                .foregroundColor(Color(hex: "#9B59B6"))

            if let name = viewModel.fileName {
                HStack {
                    Image(systemName: "doc.badge.checkmark").foregroundColor(.green)
                    Text(name).font(.subheadline).lineLimit(1)
                    Spacer()
                    Button("Change") { viewModel.isPickerPresented = true }
                        .foregroundColor(Color(hex: "#9B59B6"))
                }
            } else {
                Button { viewModel.isPickerPresented = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                       "screen": "page_adjust",
                       "source": "empty_state"
                    ])
                } label: {
                    HStack {
                        Image(systemName: "folder.fill")
                        Text("Select PDF File").fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(hex: "#9B59B6"))
                    .cornerRadius(10)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .overlay(AnimatedGradientBorder.pdfTools.clipShape(RoundedRectangle(cornerRadius: 24)))
        .cornerRadius(24)
        .padding(.horizontal, 16)
    }

    // MARK: - Reorder Card

    private var reorderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Reorder Pages", systemImage: "arrow.up.arrow.down")
                .font(.headline)
                .foregroundColor(Color(hex: "#9B59B6"))

            Text("Long-press a row and drag to reorder.")
                .font(.caption).foregroundColor(.secondary)

            List {
                ForEach(viewModel.pageOrder, id: \.self) { pageIndex in
                    HStack(spacing: 12) {
                        Image(systemName: "line.3.horizontal").foregroundColor(.secondary)

                        if let thumb = viewModel.thumbnails[pageIndex] {
                            Image(uiImage: thumb)
                                .resizable().scaledToFit()
                                .frame(width: 40, height: 56)
                                .cornerRadius(4)
                                .shadow(radius: 2)
                        }

                        Text("Page \(pageIndex + 1)").font(.subheadline)
                        Spacer()

                        let rot = viewModel.rotations[pageIndex] ?? 0
                        if rot != 0 {
                            Text("\(rot)°")
                                .font(.caption).bold()
                                .foregroundColor(.white)
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background(Color(hex: "#9B59B6"))
                                .cornerRadius(8)
                        }

                        Image(systemName: viewModel.deletedPages.contains(pageIndex) ? "trash.fill" : "trash")
                            .foregroundColor(viewModel.deletedPages.contains(pageIndex) ? .red : .secondary)
                            .onTapGesture { viewModel.toggleDelete(page: pageIndex) }
                    }
                    .padding(.vertical, 4)
                    .opacity(viewModel.deletedPages.contains(pageIndex) ? 0.4 : 1.0)
                }
                .onMove { viewModel.movePage(from: $0, to: $1) }
            }
            .listStyle(.plain)
            .frame(height: CGFloat(viewModel.pageOrder.count) * 72 + 8)
            .environment(\.editMode, .constant(.active))
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Delete Card

    private var deleteCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Delete Pages", systemImage: "trash")
                .font(.headline)
                .foregroundColor(.red)

            if viewModel.deletedPages.isEmpty {
                Text("Tap the trash icon on any page above to mark it for deletion.")
                    .font(.caption).foregroundColor(.secondary)
            } else {
                Text("Pages marked: \(viewModel.deletedPages.sorted().map { "\($0 + 1)" }.joined(separator: ", "))")
                    .font(.subheadline).foregroundColor(.red)

                Button("Clear Selection") { viewModel.deletedPages.removeAll() }
                    .font(.caption).foregroundColor(Color(hex: "#9B59B6"))
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Rotate Card

    private var rotateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Rotate Pages", systemImage: "rotate.right")
                .font(.headline)
                .foregroundColor(Color(hex: "#9B59B6"))

            Text("Select page(s) and rotation angle.")
                .font(.caption).foregroundColor(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.pageOrder, id: \.self) { pageIndex in
                        if !viewModel.deletedPages.contains(pageIndex) {
                            Button {
                                viewModel.toggleRotateSelection(page: pageIndex)
                            } label: {
                                Text("P\(pageIndex + 1)")
                                    .font(.caption).fontWeight(.semibold)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(
                                        viewModel.rotateSelection.contains(pageIndex)
                                        ? Color(hex: "#9B59B6") : Color(.systemGray5)
                                    )
                                    .foregroundColor(
                                        viewModel.rotateSelection.contains(pageIndex) ? .white : .primary
                                    )
                                    .cornerRadius(20)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            HStack(spacing: 12) {
                ForEach([90, 180, 270], id: \.self) { angle in
                    Button {
                        viewModel.applyRotation(degrees: angle)
                        AnalyticsManager.shared.logEvent("page_rotated", params: [
                            "angle": angle,
                            "pages_count": viewModel.rotateSelection.count
                        ])
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: angle == 180
                                  ? "arrow.uturn.right"
                                  : (angle == 90 ? "rotate.right" : "rotate.left"))
                            Text("\(angle)°").font(.caption).fontWeight(.semibold)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            viewModel.rotateSelection.isEmpty ? Color.gray : Color(hex: "#9B59B6")
                        )
                        .cornerRadius(10)
                    }
                    .disabled(viewModel.rotateSelection.isEmpty)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Apply Button

    private var applyButton: some View {
        Button {
            AnalyticsManager.shared.logEvent("page_adjust_started", params: [
                "deleted_pages": viewModel.deletedPages.count,
                "total_pages": viewModel.pageOrder.count
            ])
            viewModel.applyAdjustments { success, msg in
                AnalyticsManager.shared.logEvent("page_adjust_completed", params: [
                    "success": success,
                    "deleted_pages": viewModel.deletedPages.count
                ])
                alertMessage = msg
                showAlert = !success
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "slider.horizontal.3")
                Text("Apply & Save PDF").fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(hex: "#9B59B6"))
            .cornerRadius(24)
        }
        .padding(.horizontal, 16)
    }
}
