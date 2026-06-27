//
//  MergePDFView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import UniformTypeIdentifiers
import Combine

struct MergePDFView: View {
    
    // MARK: - ViewModel
    @StateObject private var viewModel = MergePDFViewModel()
    @Environment(\.dismiss) private var dismiss
    @StateObject private var interLoader = InterstitialAdLoader()
    
    // MARK: - Local State
    @State private var didAppear = false
    @State private var alertMessage = ""
    @State private var showAlert    = false

    // MARK: - Body
    var body: some View {
        VStack(spacing: 0) {
            if viewModel.selectedURLs.isEmpty {
                emptyState
            } else {
                fileList
            }
            bottomBar
        }
        .navigationTitle("Merge PDFs")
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
            AnalyticsManager.shared.logScreen("merge_pdf_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { viewModel.isPickerPresented = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                        "screen": "merge_pdf",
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
            if let url = viewModel.mergedPDFURL {
                ShareSheet(items: [url])
            }
        }
        .alert(alertMessage, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        }
        .overlay {
            if viewModel.isMerging {
                LoadingOverlay(message: "Merging PDFs...")
            }
        }
    }

    private var emptyState: some View {
        VStack {
            Spacer()
            VStack(spacing: 24) {
                ZStack {
                    Circle().fill(Color.orange.opacity(0.1)).frame(width: 70, height: 70)
                    Image(systemName: "arrow.triangle.merge")
                        .font(.system(size: 40))
                        .foregroundColor(.orange)
                }
                VStack(spacing: 8) {
                    Text("Merge PDF Files").font(.title2).fontWeight(.semibold)
                    Text("Add 2 or more PDF files to\nmerge them into one")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                Button { viewModel.isPickerPresented = true } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                        Text("Add PDF Files").fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 32).padding(.vertical, 14)
                    .background(Color.orange)
                    .cornerRadius(14)
                }
            }
            .padding(30)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(.systemBackground)))
            .overlay(AnimatedGradientBorder.merge.clipShape(RoundedRectangle(cornerRadius: 24)))
            .padding(.horizontal)
            Spacer()
        }
    }

    private var fileList: some View {
        List {
            Section {
                ForEach(Array(viewModel.selectedURLs.enumerated()), id: \.offset) { index, url in
                    HStack(spacing: 12) {
                        Image(systemName: "doc.fill")
                            .foregroundColor(.red)
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(url.lastPathComponent)
                                .font(.system(size: 14, weight: .medium))
                                .lineLimit(2)
                            Text("PDF Document")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text("\(index + 1)")
                            .font(.caption).foregroundColor(.white)
                            .padding(6)
                            .background(Color.orange)
                            .clipShape(Circle())
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { viewModel.removePDF(at: $0.first ?? 0) }
                .onMove   { viewModel.movePDF(from: $0, to: $1) }
            } header: {
                Text("Files to merge (\(viewModel.selectedURLs.count))")
            } footer: {
                Text("Drag to reorder. Files will be merged in this order.")
            }
        }
        .listStyle(.insetGrouped)
        .environment(\.editMode, .constant(.active))
    }

    private var bottomBar: some View {
        VStack(spacing: 12) {
            if viewModel.selectedURLs.count >= 2 {
                Button {
                    viewModel.mergePDFs { success, msg in
                        AnalyticsManager.shared.logEvent("pdf_merge_completed", params: [
                             "success": success,
                             "files_count": viewModel.selectedURLs.count
                        ])
                        alertMessage = msg
                        if !success { showAlert = true }
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.triangle.merge")
                        Text("Merge \(viewModel.selectedURLs.count) Files").fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .cornerRadius(12)
                }
            }
            Button { viewModel.isPickerPresented = true } label: {
                HStack {
                    Image(systemName: "plus")
                    Text("Add More PDFs")
                }
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange, lineWidth: 1.5))
            }
        }
        .padding(16)
        .background(Color(.systemBackground).shadow(color: .black.opacity(0.08), radius: 8, y: -4))
    }
}
