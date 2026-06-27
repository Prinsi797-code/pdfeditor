//
//  PDFToTextView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

//
//  PDFToTextView.swift
//  scanner
//
//  Features/PDF/PDFToTextView.swift
//

import SwiftUI
import UniformTypeIdentifiers

struct PDFToTextView: View {

    // MARK: - ViewModel
    @StateObject private var viewModel = PDFToTextViewModel()
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var didAppear = false

    // MARK: - Local State
    @State private var alertMessage = ""
    @Environment(\.dismiss) private var dismiss
    @State private var showAlert    = false

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                filePickerCard

                if viewModel.pdfDocument != nil {
                    extractButton
                }

                if !viewModel.extractedText.isEmpty {
                    extractedTextCard
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .navigationTitle("PDF To Text")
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
            AnalyticsManager.shared.logScreen("pad_text_screen")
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
            if viewModel.isExtracting {
                LoadingOverlay(message: "Extracting text...")
            }
        }
    }

    // MARK: - File Picker Card

    private var filePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select PDF", systemImage: "doc.fill")
                .font(.headline)
                .foregroundColor(Color(hex: "#8E44AD"))

            if viewModel.pdfDocument != nil {
                Button("Change File") { viewModel.isPickerPresented = true }
                    .foregroundColor(Color(hex: "#8E44AD"))
            } else {
                Button { viewModel.isPickerPresented = true } label: {
                    HStack {
                        Image(systemName: "folder.fill")
                        Text("Select PDF File").fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(hex: "#8E44AD"))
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

    // MARK: - Extract Button

    private var extractButton: some View {
        Button {
            viewModel.extractText { success, msg in
                alertMessage = msg
                showAlert    = !success
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "doc.text")
                Text("Extract Text").fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(hex: "#8E44AD"))
            .cornerRadius(12)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Extracted Text Card

    private var extractedTextCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Extracted Text", systemImage: "text.alignleft")
                    .font(.headline)
                    .foregroundColor(Color(hex: "#8E44AD"))
                Spacer()
                Button("Save .txt") { viewModel.showShareSheet = true }
                    .foregroundColor(Color(hex: "#8E44AD"))
                    .fontWeight(.medium)
            }

            ScrollView {
                Text(viewModel.extractedText)
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
            }
            .frame(maxHeight: 300)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }
}
