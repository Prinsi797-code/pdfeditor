//
//  PDFToImageView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//


import SwiftUI
import UniformTypeIdentifiers
import Combine

struct PDFToImageView: View {

    // MARK: - ViewModel
    @StateObject private var viewModel = PDFToImageViewModel()
    @Environment(\.dismiss) private var dismiss
    // MARK: - Local State
    @State private var alertMessage = ""
    @State private var showAlert    = false

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                filePickerCard

                if viewModel.pdfDocument != nil {
                    dpiCard
                    convertButton
                }

                if !viewModel.convertedImages.isEmpty {
                    previewGrid
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .navigationTitle("PDF To Image")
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
        .onAppear {
            AnalyticsManager.shared.logScreen("pdf_to_image_screen")
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $viewModel.isPickerPresented) {
            DocumentPickerView(contentTypes: [.pdf]) { url in
                viewModel.loadPDF(url: url)
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            ShareSheet(items: viewModel.imageURLs)
        }
        .alert(alertMessage, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        }
        .overlay {
            if viewModel.isConverting {
                LoadingOverlay(message: "Converting pages...")
            }
        }
    }

    // MARK: - File Picker Card

    private var filePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select PDF", systemImage: "doc.fill")
                .font(.headline)
                .foregroundColor(Color(hex: "#F39C12"))

            if viewModel.pdfDocument != nil {
                Button("Change File") { viewModel.isPickerPresented = true }
                    .foregroundColor(Color(hex: "#F39C12"))
            } else {
                Button { viewModel.isPickerPresented = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                      "screen": "pdf_to_image", "source": "empty_state"
                    ])
                } label: {
                    HStack {
                        Image(systemName: "folder.fill")
                        Text("Select PDF File").fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(hex: "#F39C12"))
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

    // MARK: - DPI Card

    private var dpiCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Quality (DPI): \(Int(viewModel.dpi))", systemImage: "dial.medium")
                .font(.headline)
                .foregroundColor(Color(hex: "#F39C12"))

            Slider(value: $viewModel.dpi, in: 72...300, step: 36)
                .tint(Color(hex: "#F39C12"))

            HStack {
                Text("Low (72)").font(.caption).foregroundColor(.secondary)
                Spacer()
                Text("High (300)").font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Convert Button

    private var convertButton: some View {
        Button {
            AnalyticsManager.shared.logEvent("pdf_to_image_started", params: [
              "dpi": Int(viewModel.dpi)
            ])
            viewModel.convert { success, msg in
                AnalyticsManager.shared.logEvent("pdf_to_image_completed", params: [
                  "success": success, "dpi": Int(viewModel.dpi)
                ])
                alertMessage = msg
                showAlert    = !success
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "photo.on.rectangle")
                Text("Convert to Images").fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(hex: "#F39C12"))
            .cornerRadius(24)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Preview Grid

    private var previewGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Preview (\(viewModel.convertedImages.count) images)", systemImage: "photo.stack")
                    .font(.headline)
                    .foregroundColor(Color(hex: "#F39C12"))
                Spacer()
                Button("Save All") { viewModel.showShareSheet = true }
                    .foregroundColor(Color(hex: "#F39C12"))
                    .fontWeight(.medium)
            }

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: 12
            ) {
                ForEach(Array(viewModel.convertedImages.enumerated()), id: \.offset) { index, image in
                    VStack(spacing: 6) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .cornerRadius(8)
                            .shadow(radius: 4)
                        Text("Page \(index + 1)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }
}
