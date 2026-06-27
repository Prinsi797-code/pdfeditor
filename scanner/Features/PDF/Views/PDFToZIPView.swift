//
//  PDFToZIPView.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import UniformTypeIdentifiers


struct PDFToZIPView: View {
    @StateObject private var viewModel = PDFToZIPViewModel()
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var didAppear = false
    @State private var alertMessage    = ""
    @State private var showAlert       = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.selectedURLs.isEmpty { emptyState } else { fileList }
            bottomBar
        }
        .navigationTitle("PDF To ZIP")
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
            AnalyticsManager.shared.logScreen("pdf_to_zip_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { viewModel.isPickerPresented = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                        "screen": "pdf_to_zip",
                        "source": "empty_state"
                    ])
                } label: {
                    Image(systemName: "plus").fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $viewModel.isPickerPresented) {
            MultiDocumentPickerView(contentTypes: [.pdf]) { urls in
                urls.forEach { viewModel.addPDF(url: $0) }
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let url = viewModel.outputURL { ActivityShareSheet(activityItems: [url]) }
        }
        .alert(alertMessage, isPresented: $showAlert) { Button("OK", role: .cancel) {} }
        .overlay { if viewModel.isZipping { LoadingOverlay(message: "Creating ZIP...") } }
    }

    private var emptyState: some View {
        VStack {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(.systemBackground))
                    .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                    .overlay(AnimatedGradientBorder.default.clipShape(RoundedRectangle(cornerRadius: 24)))
                VStack(spacing: 24) {
                    ZStack {
                        Circle().fill(Color(hex: "#1ABC9C").opacity(0.1)).frame(width: 70, height: 70)
                        Image(systemName: "archivebox").font(.system(size: 40)).foregroundColor(Color(hex: "#1ABC9C"))
                    }
                    VStack(spacing: 8) {
                        Text("PDF To ZIP").font(.title2).fontWeight(.semibold)
                        Text("Select PDF files to compress\nthem into a ZIP archive")
                            .font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)
                    }
                    Button { viewModel.isPickerPresented = true
                        AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                                "screen": "pdf_to_zip",
                                "source": "bottom_bar",
                                "existing_files_count": viewModel.selectedURLs.count
                            ])
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "plus.circle.fill")
                            Text("Add PDF Files").fontWeight(.semibold)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 32).padding(.vertical, 14)
                        .background(Color(hex: "#1ABC9C")).cornerRadius(14)
                    }
                }
                .padding(24)
            }
            .frame(width: 320, height: 300)
            Spacer()
        }
        .padding()
    }

    private var fileList: some View {
        List {
            ForEach(Array(viewModel.selectedURLs.enumerated()), id: \.offset) { _, url in
                HStack(spacing: 12) {
                    Image(systemName: "doc.fill").foregroundColor(.red).font(.title3)
                    Text(url.lastPathComponent).font(.system(size: 14, weight: .medium)).lineLimit(2)
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            .onDelete { viewModel.removePDF(at: $0.first ?? 0) }
        }
        .listStyle(.insetGrouped)
    }

    private var bottomBar: some View {
        VStack(spacing: 12) {
            if !viewModel.selectedURLs.isEmpty {
                Button {
                    AnalyticsManager.shared.logEvent("zip_create_started", params: [
                        "files_count": viewModel.selectedURLs.count
                    ])
                    viewModel.createZIP { success, msg in
                        AnalyticsManager.shared.logEvent("zip_create_completed", params: [
                            "success": success,
                            "files_count": viewModel.selectedURLs.count
                        ])
                        alertMessage = msg
                        showAlert = !success
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "archivebox")
                        Text("Create ZIP (\(viewModel.selectedURLs.count) files)").fontWeight(.semibold)
                    }
                    .foregroundColor(.white).frame(maxWidth: .infinity)
                    .padding(.vertical, 14).background(Color(hex: "#1ABC9C")).cornerRadius(12)
                }
            }
            Button { viewModel.isPickerPresented = true } label: {
                HStack {
                    Image(systemName: "plus")
                    Text("Add More PDFs")
                }
                .foregroundColor(Color(hex: "#1ABC9C")).frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(hex: "#1ABC9C"), lineWidth: 1.5))
            }
        }
        .padding(16)
        .background(Color(.systemBackground).shadow(color: .black.opacity(0.08), radius: 8, y: -4))
    }
}
