//
//  CompressPDFView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import PDFKit
import UniformTypeIdentifiers
import Combine

struct CompressPDFView: View {
    
    // MARK: - ViewModel
    @StateObject private var viewModel = CompressPDFViewModel()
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
                    qualityCard
                    compressButton
                }

                if let info = viewModel.resultInfo {
                    resultCard(info)
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .navigationTitle("Compress PDF")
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
            AnalyticsManager.shared.logScreen("compress_pdf_screen")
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
            if viewModel.isCompressing {
                LoadingOverlay(message: "Compressing PDF…")
            }
        }
    }

    // MARK: - File Picker Card

    private var filePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select PDF", systemImage: "doc.fill")
                .font(.headline)
                .foregroundColor(Color(hex: "#3498DB"))

            if let name = viewModel.originalFileName {
                HStack {
                    Image(systemName: "doc.badge.checkmark").foregroundColor(.green)
                    Text(name).font(.subheadline).lineLimit(1)
                    Spacer()
                    Button("Change") { viewModel.isPickerPresented = true }
                        .foregroundColor(Color(hex: "#3498DB"))
                }
            } else {
                Button { viewModel.isPickerPresented = true } label: {
                    HStack {
                        Image(systemName: "folder.fill")
                        Text("Select PDF File").fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(hex: "#3498DB"))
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

    // MARK: - Quality Card

    private var qualityCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Compression Quality", systemImage: "slider.horizontal.3")
                .font(.headline)
                .foregroundColor(Color(hex: "#3498DB"))

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Image Quality: \(Int(viewModel.imageQuality * 100))%")
                        .font(.subheadline).foregroundColor(.secondary)
                    Spacer()
                    Text(viewModel.qualityLabel)
                        .font(.caption).bold()
                        .foregroundColor(viewModel.qualityLabelColor)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(viewModel.qualityLabelColor.opacity(0.12))
                        .cornerRadius(8)
                }
                Slider(value: $viewModel.imageQuality, in: 0.1...1.0, step: 0.1)
                    .tint(Color(hex: "#3498DB"))
                HStack {
                    Text("Max Compress").font(.caption).foregroundColor(.secondary)
                    Spacer()
                    Text("Best Quality").font(.caption).foregroundColor(.secondary)
                }
            }

            Divider()

            Toggle(isOn: $viewModel.removeMetadata) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Remove Metadata").font(.subheadline).fontWeight(.medium)
                    Text("Strips author, creation date, etc.")
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .tint(Color(hex: "#3498DB"))

            if let origSize = viewModel.originalFileSize {
                HStack {
                    Image(systemName: "doc").foregroundColor(.secondary)
                    Text("Original size: \(origSize)")
                        .font(.subheadline).foregroundColor(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Compress Button

    private var compressButton: some View {
        Button {
            AnalyticsManager.shared.logEvent("pdf_compress_started", params: [
                "quality": Int(viewModel.imageQuality * 100),
                "remove_metadata": viewModel.removeMetadata
            ])
            viewModel.compress { success, msg in
                AnalyticsManager.shared.logEvent("pdf_compress_completed", params: [
                    "success": success,
                    "quality": Int(viewModel.imageQuality * 100)
                ])
                if !success {
                    alertMessage = msg
                    showAlert    = true
                }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "arrow.down.right.and.arrow.up.left")
                Text("Compress PDF").fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(hex: "#3498DB"))
            .cornerRadius(24)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Result Card

    private func resultCard(_ info: CompressPDFViewModel.ResultInfo) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Result", systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundColor(.green)

            HStack(spacing: 0) {
                statCell(title: "Original",   value: info.originalSize,   icon: "doc")
                Divider().frame(height: 50)
                statCell(title: "Compressed", value: info.compressedSize, icon: "doc.badge.arrow.up")
                Divider().frame(height: 50)
                statCell(title: "Saved",      value: info.savedPercent,   icon: "arrow.down.circle")
            }
            .padding(.vertical, 8)
            .background(Color(.systemGray6))
            .cornerRadius(12)

            Button { viewModel.showShareSheet = true
                AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                    "screen": "compress_pdf",
                    "source": "empty_state"
                ])
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "square.and.arrow.up")
                    Text("Save / Share Compressed PDF").fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.green)
                .cornerRadius(12)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Stat Cell

    private func statCell(title: String, value: String, icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.title3).foregroundColor(Color(hex: "#3498DB"))
            Text(value).font(.subheadline).fontWeight(.semibold)
            Text(title).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
