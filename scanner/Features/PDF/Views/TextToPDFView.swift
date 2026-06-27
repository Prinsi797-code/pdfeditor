//
//  TextToPDFView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import Combine

struct TextToPDFView: View {
    @StateObject private var viewModel = TextToPDFViewModel()
    @State private var alertMessage    = ""
    @State private var showAlert       = false
    @Environment(\.dismiss) private var dismiss
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var didAppear = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                textInputCard
                fontSettingsCard
                convertButton
            }
            .padding(.top, 16).padding(.bottom, 40)
        }
        .navigationTitle("Text To PDF")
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
            AnalyticsManager.shared.logScreen("text_to_pdf_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let url = viewModel.outputURL { ActivityShareSheet(activityItems: [url]) }
        }
        .alert(alertMessage, isPresented: $showAlert) { Button("OK", role: .cancel) {} }
        .overlay { if viewModel.isConverting { LoadingOverlay(message: "Creating PDF...") } }
    }

    private var textInputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Enter Text", systemImage: "text.alignleft").font(.headline).foregroundColor(.green)
            TextEditor(text: $viewModel.inputText)
                .frame(minHeight: 200).padding(10)
                .background(Color(.systemGray6)).cornerRadius(10)
                .font(.system(size: viewModel.fontSize))
            Text("\(viewModel.inputText.count) characters").font(.caption).foregroundColor(.secondary)
        }
        .padding(16).background(Color(.systemBackground)).cornerRadius(14).padding(.horizontal, 16)
    }

    private var fontSettingsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Font Settings", systemImage: "textformat").font(.headline).foregroundColor(.green)
            VStack(alignment: .leading, spacing: 8) {
                Text("Font Size: \(Int(viewModel.fontSize))pt").font(.subheadline).foregroundColor(.secondary)
                Slider(value: $viewModel.fontSize, in: 10...30, step: 2).tint(.green)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Font Family").font(.subheadline).foregroundColor(.secondary)
                Picker("Font", selection: $viewModel.fontName) {
                    ForEach(viewModel.availableFonts, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu).tint(.green)
            }
        }
        .padding(16).background(Color(.systemBackground)).cornerRadius(14).padding(.horizontal, 16)
    }

    private var convertButton: some View {
        Button {
            AnalyticsManager.shared.logEvent("text_to_pdf_started", params: [
                "char_count": viewModel.inputText.count,
                "font_size": Int(viewModel.fontSize),
                "font_name": viewModel.fontName
            ])
            viewModel.convertToPDF { success, msg in
                AnalyticsManager.shared.logEvent("text_to_pdf_completed", params: [
                  "success": success
                ])
                alertMessage = msg; showAlert = !success }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "doc.badge.plus")
                Text("Convert to PDF").fontWeight(.semibold)
            }
            .foregroundColor(.white).frame(maxWidth: .infinity)
            .padding(.vertical, 14).background(Color.green).cornerRadius(12)
        }
        .padding(.horizontal, 16)
    }
}
