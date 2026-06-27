//
//  SplitPDFView.swift
//  scanner
//
//  Features/PDF/SplitPDFView.swift
//

import SwiftUI
import UniformTypeIdentifiers
import Combine

struct SplitPDFView: View {

    // MARK: - ViewModel
    @StateObject private var viewModel = SplitPDFViewModel()
    @StateObject private var interLoader = InterstitialAdLoader()

    // MARK: - Local State
    @Environment(\.dismiss) private var dismiss
    @State private var didAppear = false
    @State private var alertMessage = ""
    @State private var showAlert    = false

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                filePickerCard

                if viewModel.pdfDocument != nil {
                    splitModeCard

                    if viewModel.splitMode == .byRange {
                        rangeCard
                    }

                    splitButton
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .navigationTitle("Split PDF")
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
            AnalyticsManager.shared.logScreen("split_pdf_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $viewModel.isPickerPresented) {
            DocumentPickerView(contentTypes: [.pdf]) { url in
                viewModel.loadPDF(url: url)
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if !viewModel.splitURLs.isEmpty {
                ShareSheet(items: viewModel.splitURLs)
            }
        }
        .alert(alertMessage, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        }
        .overlay {
            if viewModel.isSplitting {
                LoadingOverlay(message: "Splitting PDF...")
            }
        }
    }

    // MARK: - File Picker Card

    private var filePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Selected File", systemImage: "doc.fill")
                .font(.headline)
                .foregroundColor(.green)

            if let url = viewModel.pdfURL {
                HStack(spacing: 12) {
                    Image(systemName: "doc.fill")
                        .foregroundColor(.red)
                        .font(.title2)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(url.lastPathComponent)
                            .font(.system(size: 14, weight: .medium))
                            .lineLimit(2)
                        Text("\(viewModel.totalPages) pages")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button("Change") { viewModel.isPickerPresented = true }
                        .font(.caption)
                        .foregroundColor(.green)
                }
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(15)
            } else {
                Button { viewModel.isPickerPresented = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                        "screen": "split_pdf", "source": "empty_state"
                    ])
                } label: {
                    HStack {
                        Image(systemName: "folder.fill")
                        Text("Select PDF File").fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.green)
                    .cornerRadius(15)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .overlay(AnimatedGradientBorder.split.clipShape(RoundedRectangle(cornerRadius: 24)))
        .cornerRadius(24)
        .padding(.horizontal, 16)
    }

    // MARK: - Split Mode Card

    private var splitModeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Split Mode", systemImage: "scissors")
                .font(.headline)
                .foregroundColor(.green)

            Picker("Split Mode", selection: $viewModel.splitMode) {
                ForEach(SplitPDFViewModel.SplitMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Range Card

    private var rangeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Page Range", systemImage: "textformat.123")
                .font(.headline)
                .foregroundColor(.green)

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("From Page").font(.caption).foregroundColor(.secondary)
                    TextField("1", text: $viewModel.rangeStart)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numberPad)
                        .frame(maxWidth: .infinity)
                }

                Image(systemName: "arrow.right")
                    .foregroundColor(.secondary)
                    .padding(.top, 20)

                VStack(alignment: .leading, spacing: 6) {
                    Text("To Page").font(.caption).foregroundColor(.secondary)
                    TextField("\(viewModel.totalPages)", text: $viewModel.rangeEnd)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numberPad)
                        .frame(maxWidth: .infinity)
                }
            }

            Text("Total pages: \(viewModel.totalPages)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(24)
        .padding(.horizontal, 16)
    }

    // MARK: - Split Button

    private var splitButton: some View {
        Button {
            AnalyticsManager.shared.logEvent("pdf_split_started", params: [
                "total_pages": viewModel.totalPages,
                "mode": viewModel.splitMode.rawValue
            ])
            viewModel.splitPDF { success, msg in
                AnalyticsManager.shared.logEvent("pdf_split_completed", params: [
                  "success": success, "mode": viewModel.splitMode.rawValue
                ])
                alertMessage = msg
                showAlert    = !success
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "scissors")
                Text("Split PDF").fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.green)
            .cornerRadius(12)
        }
        .padding(.horizontal, 16)
    }
}
