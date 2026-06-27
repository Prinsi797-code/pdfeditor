//
//  PDFToTextViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import PDFKit
import Combine

// MARK: - PDF To Text ViewModel
final class PDFToTextViewModel: ObservableObject {

    // MARK: Published
    @Published var pdfDocument:       PDFDocument? = nil
    @Published var isPickerPresented: Bool         = false
    @Published var isExtracting:      Bool         = false
    @Published var extractedText:     String       = ""
    @Published var showShareSheet:    Bool         = false
    @Published var outputURL:         URL?         = nil

    // MARK: - Load
    func loadPDF(url: URL) {
        pdfDocument   = PDFDocument(url: url)
        extractedText = ""
        outputURL     = nil
    }

    // MARK: - Extract
    func extractText(completion: @escaping (Bool, String) -> Void) {
        guard let doc = pdfDocument else {
            completion(false, "Please select a PDF file first.")
            return
        }

        isExtracting = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            var text = ""
            for i in 0..<doc.pageCount {
                guard let page = doc.page(at: i), let pageText = page.string else { continue }
                text += "--- Page \(i + 1) ---\n\(pageText)\n\n"
            }

            let outURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("ExtractedText_\(Int(Date().timeIntervalSince1970)).txt")

            do {
                try text.write(to: outURL, atomically: true, encoding: .utf8)
            } catch {
                DispatchQueue.main.async {
                    self.isExtracting = false
                    completion(false, "Failed to save text file.")
                }
                return
            }

            DispatchQueue.main.async {
                self.extractedText  = text
                self.outputURL      = outURL
                self.isExtracting   = false
                self.showShareSheet = !text.isEmpty
                let msg = text.isEmpty ? "No text found in PDF." : "Text extracted successfully!"
                completion(!text.isEmpty, msg)
            }
        }
    }
}
