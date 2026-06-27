//
//  PDFToImageViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import PDFKit
import Combine

// MARK: - PDF To Image ViewModel
final class PDFToImageViewModel: ObservableObject {

    // MARK: Published
    @Published var pdfDocument:       PDFDocument? = nil
    @Published var isPickerPresented: Bool         = false
    @Published var isConverting:      Bool         = false
    @Published var convertedImages:   [UIImage]    = []
    @Published var dpi:               CGFloat      = 150
    @Published var showShareSheet:    Bool         = false
    @Published var imageURLs:         [URL]        = []

    // MARK: - Load
    func loadPDF(url: URL) {
        pdfDocument     = PDFDocument(url: url)
        convertedImages = []
        imageURLs       = []
    }

    // MARK: - Convert
    func convert(completion: @escaping (Bool, String) -> Void) {
        guard let doc = pdfDocument else {
            completion(false, "Please select a PDF file first.")
            return
        }

        isConverting    = true
        convertedImages = []
        imageURLs       = []
        let scale       = dpi / 72.0

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            var images = [UIImage]()
            var urls   = [URL]()

            for i in 0..<doc.pageCount {
                guard let page = doc.page(at: i) else { continue }
                let bounds = page.bounds(for: .mediaBox)
                let size   = CGSize(width: bounds.width * scale, height: bounds.height * scale)

                let img = UIGraphicsImageRenderer(size: size).image { ctx in
                    UIColor.white.setFill()
                    ctx.fill(CGRect(origin: .zero, size: size))
                    ctx.cgContext.translateBy(x: 0, y: size.height)
                    ctx.cgContext.scaleBy(x: scale, y: -scale)
                    page.draw(with: .mediaBox, to: ctx.cgContext)
                }
                images.append(img)

                if let data = img.jpegData(compressionQuality: 0.9) {
                    let url = FileManager.default.temporaryDirectory
                        .appendingPathComponent("Page_\(i + 1).jpg")
                    try? data.write(to: url)
                    urls.append(url)
                }
            }

            DispatchQueue.main.async {
                self.convertedImages = images
                self.imageURLs       = urls
                self.isConverting    = false
                self.showShareSheet  = !urls.isEmpty
                let msg = images.isEmpty
                    ? "Conversion failed."
                    : "Converted \(images.count) page(s) to images!"
                completion(!images.isEmpty, msg)
            }
        }
    }
}
