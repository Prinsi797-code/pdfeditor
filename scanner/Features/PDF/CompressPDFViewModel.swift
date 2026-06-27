//
//  CompressPDFViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 18/04/26.
//

import SwiftUI
import PDFKit
import Combine

// MARK: - Compress PDF ViewModel
final class CompressPDFViewModel: ObservableObject {

    // MARK: Result
    struct ResultInfo {
        let originalSize:   String
        let compressedSize: String
        let savedPercent:   String
    }

    // MARK: Published — Input
    @Published var pdfDocument:       PDFDocument? = nil
    @Published var originalFileName:  String?      = nil
    @Published var originalFileSize:  String?      = nil
    @Published var originalFileURL:   URL?         = nil
    @Published var isPickerPresented: Bool         = false

    // MARK: Published — Settings
    @Published var imageQuality:  Double = 0.6
    @Published var removeMetadata: Bool  = true

    // MARK: Published — Output
    @Published var isCompressing: Bool        = false
    @Published var outputURL:     URL?        = nil
    @Published var showShareSheet: Bool       = false
    @Published var resultInfo:    ResultInfo? = nil
    @Environment(\.dismiss) private var dismiss

    // MARK: Computed
    var qualityLabel: String {
        switch imageQuality {
        case ..<0.3: return "High Compress"
        case ..<0.6: return "Balanced"
        default:     return "High Quality"
        }
    }

    var qualityLabelColor: Color {
        switch imageQuality {
        case ..<0.3: return .red
        case ..<0.6: return .orange
        default:     return .green
        }
    }

    // MARK: - Load PDF
    func loadPDF(url: URL) {
        pdfDocument      = PDFDocument(url: url)
        originalFileURL  = url
        originalFileName = url.lastPathComponent
        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
            originalFileSize = formatBytes(size)
        }
        resultInfo = nil
        outputURL  = nil
    }

    // MARK: - Compress
    func compress(completion: @escaping (Bool, String) -> Void) {
        guard let doc = pdfDocument, let srcURL = originalFileURL else {
            completion(false, "Please select a PDF file first.")
            return
        }

        isCompressing = true
        let quality   = imageQuality

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let outURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("Compressed_\(Int(Date().timeIntervalSince1970)).pdf")

            var pageImages: [(UIImage, CGRect)] = []
            for i in 0..<doc.pageCount {
                guard let page = doc.page(at: i) else { continue }
                let bounds = page.bounds(for: .mediaBox)
                let scale: CGFloat = quality >= 0.7 ? 2.0 : 1.5
                let size   = CGSize(width: bounds.width * scale, height: bounds.height * scale)

                let img = UIGraphicsImageRenderer(size: size).image { ctx in
                    UIColor.white.setFill()
                    ctx.fill(CGRect(origin: .zero, size: size))
                    ctx.cgContext.translateBy(x: 0, y: size.height)
                    ctx.cgContext.scaleBy(x: scale, y: -scale)
                    page.draw(with: .mediaBox, to: ctx.cgContext)
                }
                pageImages.append((img, bounds))
            }

            guard !pageImages.isEmpty else {
                DispatchQueue.main.async {
                    self.isCompressing = false
                    completion(false, "Could not render PDF pages.")
                }
                return
            }

            // Step 2: Write images into new PDF
            let pdfRenderer = UIGraphicsPDFRenderer(
                bounds: CGRect(origin: .zero, size: pageImages[0].1.size)
            )

            do {
                try pdfRenderer.writePDF(to: outURL) { ctx in
                    for (img, bounds) in pageImages {
                        let pageRect = CGRect(origin: .zero, size: bounds.size)
                        ctx.beginPage(withBounds: pageRect, pageInfo: [:])
                        if let jpeg = img.jpegData(compressionQuality: quality),
                           let recompressed = UIImage(data: jpeg) {
                            recompressed.draw(in: pageRect)
                        } else {
                            img.draw(in: pageRect)
                        }
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.isCompressing = false
                    completion(false, "Failed to write PDF: \(error.localizedDescription)")
                }
                return
            }

            let origBytes = (try? srcURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            let compBytes = (try? outURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            let saved     = origBytes > 0 ? Int((1.0 - Double(compBytes) / Double(origBytes)) * 100) : 0

            DispatchQueue.main.async {
                self.outputURL     = outURL
                self.resultInfo    = ResultInfo(
                    originalSize:   self.formatBytes(origBytes),
                    compressedSize: self.formatBytes(compBytes),
                    savedPercent:   "\(max(0, saved))%"
                )
                self.isCompressing  = false
                self.showShareSheet = true
                completion(true, "Compressed successfully!")
            }
        }
    }

    // MARK: - Helper
    private func formatBytes(_ bytes: Int) -> String {
        let mb = Double(bytes) / (1024 * 1024)
        let kb = Double(bytes) / 1024
        return mb >= 1 ? String(format: "%.1f MB", mb) : String(format: "%.0f KB", kb)
    }
}
