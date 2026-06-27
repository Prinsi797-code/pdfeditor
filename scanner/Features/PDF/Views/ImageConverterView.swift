//
//  ImageConverterView.swift
//  scanner
//
//  Created by Hevin Technoweb on 29/04/26.
//

//
//  ImageConverterView.swift
//  scanner
//

import SwiftUI
import UniformTypeIdentifiers
import Combine

struct ImageConverterView: View {
    let conversionType: ImageConversionType

    @StateObject private var viewModel: ImageConverterViewModel
    @State private var alertMessage = ""
    @State private var showAlert    = false

    init(conversionType: ImageConversionType) {
        self.conversionType = conversionType
        _viewModel = StateObject(
            wrappedValue: ImageConverterViewModel(type: conversionType)
        )
    }

    private var accent: Color { Color(hex: conversionType.accentHex) }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                filePickerCard
                if viewModel.selectedImage != nil {
                    previewCard
                    convertButton
                }
                if let converted = viewModel.convertedImage {
                    convertedPreviewCard(image: converted)
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .navigationTitle(conversionType.title)
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
        // Image Picker (photo library + files)
//        .sheet(isPresented: $viewModel.isPickerPresented) {
//            DocumentPickerView(contentTypes: conversionType.allowedUTTypes) {
//                viewModel.loadImage(url: $0)
//            }
//        }
        .sheet(isPresented: $viewModel.isPickerPresented) {
            PHPickerView(allowedTypes: conversionType.allowedUTTypes) { image, url in
                guard let image else { return }

                let ext = url?.pathExtension.lowercased() ?? ""
                let isValid: Bool = {
                    switch conversionType {
                    case .jpgToPng:  return ext == "jpg" || ext == "jpeg"
                    case .jpegToPng: return ext == "jpeg" || ext == "jpg"
                    case .pngToJpg:  return ext == "png"
                    }
                }()

                if isValid {
                    viewModel.selectedImage    = image
                    viewModel.selectedImageURL = url
                    viewModel.convertedImage   = nil
                    viewModel.outputURL        = nil
                } else {
                    alertMessage = "Please select a \(conversionType.allowedUTTypes.first?.preferredFilenameExtension?.uppercased() ?? "") image only."
                    showAlert    = true
                }
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let url = viewModel.outputURL {
                ActivityShareSheet(activityItems: [url])
            }
        }
        .alert(alertMessage, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        }
        .overlay {
            if viewModel.isConverting {
                LoadingOverlay(message: "Converting image...")
            }
        }
    }

    // MARK: - File Picker Card
    private var filePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select Image", systemImage: "photo.fill")
                .font(.headline)
                .foregroundColor(accent)

            if viewModel.selectedImage != nil {
                Button("Change Image") {
                    viewModel.isPickerPresented = true
                }
                .foregroundColor(accent)
            } else {
                Button {
                    viewModel.isPickerPresented = true
                } label: {
                    HStack {
                        Image(systemName: "folder.fill")
                        Text("Select \(sourceLabel) Image")
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(accent)
                    .cornerRadius(10)
                }

                Text("Supported: \(sourceLabel) files")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .overlay(
            AnimatedGradientBorder.default
                .clipShape(RoundedRectangle(cornerRadius: 24))
        )
        .cornerRadius(24)
        .padding(.horizontal, 16)
    }

    // MARK: - Source Image Preview
    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Source Image", systemImage: "photo")
                .font(.headline)
                .foregroundColor(accent)

            if let img = viewModel.selectedImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 220)
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
            }

            if let url = viewModel.selectedImageURL {
                HStack(spacing: 6) {
                    Image(systemName: "doc.fill")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text(url.lastPathComponent)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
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
            viewModel.convert { success, msg in
                alertMessage = msg
                if !success { showAlert = true }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "arrow.2.squarepath")
                Text("Convert to \(conversionType.outputExtension.uppercased())")
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(accent)
            .cornerRadius(12)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Converted Image Preview + Save
    private func convertedPreviewCard(image: UIImage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(
                    "Converted (\(conversionType.outputExtension.uppercased()))",
                    systemImage: "checkmark.circle.fill"
                )
                .font(.headline)
                .foregroundColor(accent)

                Spacer()

                Button("Save / Share") {
                    viewModel.showShareSheet = true
                }
                .foregroundColor(accent)
                .fontWeight(.medium)
            }

            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 220)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGray6))
                .cornerRadius(10)

            if let url = viewModel.outputURL {
                HStack(spacing: 6) {
                    Image(systemName: "doc.badge.checkmark")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text(url.lastPathComponent)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .padding(.horizontal, 16)
    }

    // MARK: - Helpers
    private var sourceLabel: String {
        switch conversionType {
        case .jpgToPng:  return "JPG"
        case .pngToJpg:  return "PNG"
        case .jpegToPng: return "JPEG"
        }
    }
}
