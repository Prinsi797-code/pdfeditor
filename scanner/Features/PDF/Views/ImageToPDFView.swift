//
//  ImageToPDFView.swift
//  scanner
//
//  Created by Hevin Technoweb on 16/05/26.
//

import SwiftUI
import PDFKit
import PhotosUI
import Combine

final class ImageToPDFViewModel: ObservableObject {

    @Published var selectedImages:       [UIImage] = []
    @Published var isPickerPresented:    Bool      = false
    @Published var isConverting:         Bool      = false
    @Published var isSharePresented:     Bool      = false
    @Published var isWaitingForRewardAd: Bool      = false
    @Published var errorMessage:         String?   = nil

    var outputURL: URL? = nil
    private var pendingOutputURL: URL? = nil

    func preloadRewardAd() {
        RewardAdManager.shared.loadAd()
    }

    func addImages(_ images: [UIImage]) {
        selectedImages.append(contentsOf: images)
    }

    func removeImage(at index: Int) {
        guard selectedImages.indices.contains(index) else { return }
        selectedImages.remove(at: index)
    }

    func moveImage(from source: IndexSet, to destination: Int) {
        selectedImages.move(fromOffsets: source, toOffset: destination)
    }

    func convertToPDF() {
        guard !selectedImages.isEmpty else {
            errorMessage = "Please select at least one image."
            return
        }

        isConverting = true
        errorMessage = nil

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let pdfDocument = PDFDocument()
            for (index, image) in self.selectedImages.enumerated() {
                guard let pdfPage = PDFPage(image: image) else { continue }
                pdfDocument.insert(pdfPage, at: index)
            }

            let fileName = "ImageToPDF_\(Int(Date().timeIntervalSince1970)).pdf"
            let tempURL  = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            let success  = pdfDocument.write(to: tempURL)

            DispatchQueue.main.async {
                self.isConverting = false
                if success {
                    AnalyticsManager.shared.logEvent("image_to_pdf_completed", params: ["success": true])
                    self.pendingOutputURL = tempURL
                    self.showRewardAdThenDeliver()
                } else {
                    self.errorMessage = "Failed to create PDF. Please try again."
                    AnalyticsManager.shared.logEvent("image_to_pdf_completed", params: ["success": false])
                }
            }
        }
    }

    private func showRewardAdThenDeliver() {
        let config = AdConfigManager.shared

        guard config.rewardAdFlag == .on else {
            deliverFile()
            return
        }

        isWaitingForRewardAd = true

        RewardAdManager.shared.showAd(
            onRewarded: { [weak self] in
                self?.isWaitingForRewardAd = false
                self?.deliverFile()
            },
            onSkipped: { [weak self] in
                self?.isWaitingForRewardAd = false
                self?.pendingOutputURL = nil
                self?.errorMessage = "Ad poora dekhne par file milegi. Dobara try karein."
            }
        )
    }

    private func deliverFile() {
        guard let url = pendingOutputURL else {
            errorMessage = "Something went wrong. Please try again."
            return
        }
        outputURL        = url
        isSharePresented = true
        pendingOutputURL = nil
    }
}

// MARK: - View

struct ImageToPDFView: View {

    @StateObject private var viewModel   = ImageToPDFViewModel()
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var pickerItems: [PhotosPickerItem] = []
    // ✅ onAppear dobara fire hone se bachao
    @State private var didAppear = false
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                if viewModel.selectedImages.isEmpty {
                    emptyStateView
                } else {
                    imageGridView
                }
                Spacer()
                bottomBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
            }

            if viewModel.isConverting || viewModel.isWaitingForRewardAd {
                Color.black.opacity(0.35).ignoresSafeArea()
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.6)
                    Text(viewModel.isConverting ? "Converting…" : "Loading Ad…")
                        .foregroundColor(.white)
                        .font(.subheadline)
                }
            }
        }
        .navigationTitle("Image to PDF")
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
            ToolbarItem(placement: .navigationBarTrailing) {
                if !viewModel.selectedImages.isEmpty {
                    PhotosPicker(selection: $pickerItems,
                                 maxSelectionCount: 20,
                                 matching: .images) {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .onAppear {
            guard !didAppear else { return }
            didAppear = true

            AnalyticsManager.shared.logScreen("image_to_pdf_screen")
            viewModel.preloadRewardAd()
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .onChange(of: pickerItems) { items in
            loadPickerItems(items)
        }
        .alert("Error", isPresented: isErrorPresented) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .sheet(isPresented: $viewModel.isSharePresented) {
            if let url = viewModel.outputURL {
                ShareSheet(items: [url])
            }
        }
    }

    private var isErrorPresented: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }

    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 70))
                .foregroundColor(.orange.opacity(0.8))
            Text("No Images Selected")
                .font(.title3).fontWeight(.semibold)
            Text("Select images from your photo library\nto convert them into a PDF.")
                .font(.subheadline).foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            PhotosPicker(selection: $pickerItems,
                         maxSelectionCount: 20,
                         matching: .images) {
                Label("Select Images", systemImage: "photo.on.rectangle")
                    .font(.headline).foregroundColor(.white)
                    .frame(maxWidth: 220)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .cornerRadius(14)
            }
            Spacer()
        }
        .padding(.horizontal, 32)
    }

    private var imageGridView: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(viewModel.selectedImages.indices, id: \.self) { index in
                    imageCell(index: index)
                }
            }
            .padding(16).padding(.bottom, 8)
        }
    }

    @ViewBuilder
    private func imageCell(index: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            Image(uiImage: viewModel.selectedImages[index])
                .resizable().scaledToFill()
                .frame(height: 110)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(.systemGray4), lineWidth: 1))

            Button {
                withAnimation { viewModel.removeImage(at: index) }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20)).foregroundColor(.white)
                    .background(Color.black.opacity(0.5)).clipShape(Circle())
            }
            .padding(5)

            Text("\(index + 1)")
                .font(.system(size: 10, weight: .bold)).foregroundColor(.white)
                .padding(4).background(Color.orange).clipShape(Circle())
                .padding(5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            if !viewModel.selectedImages.isEmpty {
                Text("\(viewModel.selectedImages.count) image\(viewModel.selectedImages.count == 1 ? "" : "s")")
                    .font(.subheadline).foregroundColor(.secondary)
                Spacer()
                Button {
                    AnalyticsManager.shared.logEvent("image_to_pdf_started", params: [
                        "images_count": viewModel.selectedImages.count
                    ])
                    viewModel.convertToPDF()
                } label: {
                    Label("Convert to PDF", systemImage: "doc.fill")
                        .font(.headline).foregroundColor(.white)
                        .padding(.horizontal, 24).padding(.vertical, 14)
                        .background(Color.orange).cornerRadius(14)
                }
            }
        }
    }

    private func loadPickerItems(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        Task {
            var loaded: [UIImage] = []
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    loaded.append(image)
                }
            }
            await MainActor.run {
                viewModel.addImages(loaded)
                pickerItems = []
            }
        }
    }
}
