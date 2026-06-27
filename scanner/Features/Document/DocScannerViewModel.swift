//
//  DocScannerViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 13/04/26.
//

import SwiftUI
import PDFKit
import Vision
import Combine

// MARK: - Doc Scanner ViewModel
final class DocScannerViewModel: ObservableObject {

    // MARK: Published
    @Published var folders:          [DocFolder]       = []
    @Published var showScanner:      Bool              = false
    @Published var showCamera:       Bool              = false
    @Published var selectedFolder:   DocFolder?        = nil
    @Published var selectedDocument: ScannedDocument?  = nil
    @Published var isLoading:        Bool              = false
    @Published var ocrText:          String            = ""

    // MARK: Private
    private let storageKey = "DocScannerFolders"
    private let ciContext  = CIContext()

    // MARK: Init
    init() {
        loadFolders()
        if folders.isEmpty { setupDefaultFolders() }
    }

    // MARK: - Default Setup
    private func setupDefaultFolders() {
        folders = [
            DocFolder(name: "Id Cards"),
            DocFolder(name: "Bills"),
            DocFolder(name: "New Folder")
        ]
        saveFolders()
    }

    // MARK: - Folder Operations
    func addFolder(name: String) {
        folders.append(DocFolder(name: name))
        saveFolders()
    }

    func deleteFolder(at offsets: IndexSet) {
        folders.remove(atOffsets: offsets)
        saveFolders()
    }

    func deleteFolder(_ folder: DocFolder) {
        folders.removeAll { $0.id == folder.id }
        saveFolders()
    }

    func renameFolder(_ folder: DocFolder, newName: String) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].name = newName
        saveFolders()
    }

    func toggleFavorite(_ folder: DocFolder) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].isFavorite.toggle()
        saveFolders()
    }

    // MARK: - Document Operations
    func addPDFDocument(
        name:     String,
        fileURL:  URL,
        toFolder: DocFolder,
        password: String?
    ) {
        guard let fi = folders.firstIndex(where: { $0.id == toFolder.id }) else { return }

        var imageDataArray: [Data] = []
        if let pdfDoc = PDFDocument(url: fileURL) {
            for i in 0..<min(pdfDoc.pageCount, 10) {
                if let page = pdfDoc.page(at: i) {
                    let thumb = page.thumbnail(of: CGSize(width: 600, height: 800), for: .mediaBox)
                    if let data = thumb.jpegData(compressionQuality: 0.8) {
                        imageDataArray.append(data)
                    }
                }
            }
        }

        let doc = ScannedDocument(
            id:             UUID(),
            name:           name,
            pageCount:      imageDataArray.count,
            filterType:     .original,
            imageDataArray: imageDataArray
        )

        DispatchQueue.main.async {
            self.folders[fi].documents.append(doc)
            self.saveFolders()
        }
    }

    func deleteDocument(_ document: ScannedDocument, from folder: DocFolder) {
        guard let fi = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[fi].documents.removeAll { $0.id == document.id }
        saveFolders()
    }

    func renameDocument(_ document: ScannedDocument, in folder: DocFolder, newName: String) {
        guard
            let fi = folders.firstIndex(where: { $0.id == folder.id }),
            let di = folders[fi].documents.firstIndex(where: { $0.id == document.id })
        else { return }
        folders[fi].documents[di].name = newName
        saveFolders()
    }
    
    // MARK: - Scanned Document Save (Camera / Photo picker)
    func saveScannedDocument(
        to folder: DocFolder,
        images:    [UIImage],
        name:      String,
        filter:    FilterType = .sharpBlack,
        docID:     UUID
    ) {
        guard let fi = folders.firstIndex(where: { $0.id == folder.id }) else { return }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self else { return }

            let imageDataArray: [Data] = images.compactMap { img in
                autoreleasepool { img.jpegData(compressionQuality: 0.85) }
            }

            let doc = ScannedDocument(
                id:             docID,
                name:           name,
                pageCount:      images.count,
                filterType:     filter,
                imageDataArray: imageDataArray
            )

            DispatchQueue.main.async {
                self.folders[fi].documents.append(doc)
                self.saveFolders()
            }
        }
    }

    // MARK: - PDF Generation
    func generatePDF(from document: ScannedDocument) -> URL? {
        let pdf = PDFDocument()
        for (i, image) in document.pages.enumerated() {
            guard let page = PDFPage(image: image) else { continue }
            pdf.insert(page, at: i)
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(document.name).pdf")
        return pdf.write(to: url) ? url : nil
    }

    // MARK: - Image Filter
    func applyFilter(_ image: UIImage, filter: FilterType) -> UIImage {
        guard filter != .original,
              let ciImage = CIImage(image: image)
        else { return image }

        let filterName = "CIColorControls"
        guard let ciFilter = CIFilter(name: filterName) else { return image }
        ciFilter.setValue(ciImage, forKey: kCIInputImageKey)

        switch filter {
        case .original:
            break
        case .sharpBlack:
            ciFilter.setValue(1.5,  forKey: kCIInputContrastKey)
            ciFilter.setValue(0.0,  forKey: kCIInputSaturationKey)
            ciFilter.setValue(0.05, forKey: kCIInputBrightnessKey)
        case .grayscale:
            ciFilter.setValue(1.1, forKey: kCIInputContrastKey)
            ciFilter.setValue(0.0, forKey: kCIInputSaturationKey)
        case .photo:
            ciFilter.setValue(1.1, forKey: kCIInputContrastKey)
            ciFilter.setValue(1.2, forKey: kCIInputSaturationKey)
        case .magic:
            ciFilter.setValue(1.3, forKey: kCIInputContrastKey)
            ciFilter.setValue(1.1, forKey: kCIInputSaturationKey)
            ciFilter.setValue(0.1, forKey: kCIInputBrightnessKey)
        }

        guard
            let output   = ciFilter.outputImage,
            let cgImage  = ciContext.createCGImage(output, from: output.extent)
        else { return image }

        return UIImage(cgImage: cgImage)
    }

    // MARK: - OCR
    func performOCR(on image: UIImage, completion: @escaping (String) -> Void) {
        guard let cgImage = image.cgImage else { return }

        let request = VNRecognizeTextRequest { request, _ in
            let text = (request.results as? [VNRecognizedTextObservation])?
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n") ?? ""
            DispatchQueue.main.async { completion(text) }
        }
        request.recognitionLevel    = .accurate
        request.recognitionLanguages = ["en-US"]

        DispatchQueue.global(qos: .userInitiated).async {
            try? VNImageRequestHandler(cgImage: cgImage).perform([request])
        }
    }

    // MARK: - Search
    func searchDocuments(query: String) -> [ScannedDocument] {
        guard !query.isEmpty else { return [] }
        let q = query.lowercased()
        return folders.flatMap { $0.documents }.filter {
            $0.name.lowercased().contains(q)
        }
    }

    // MARK: - Persistence
    func saveFolders() {
        guard let data = try? JSONEncoder().encode(folders) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    func loadFolders() {
        guard
            let data    = UserDefaults.standard.data(forKey: storageKey),
            let decoded = try? JSONDecoder().decode([DocFolder].self, from: data)
        else { return }
        folders = decoded
    }
}
