//
//  SplitPDFViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import PDFKit
import Combine

// MARK: - Split PDF ViewModel
final class SplitPDFViewModel: ObservableObject {

    // MARK: Split Mode
    enum SplitMode: String, CaseIterable {
        case byRange   = "By Range"
        case everyPage = "Every Page"
    }

    // MARK: Published — Input
    @Published var pdfDocument:       PDFDocument? = nil
    @Published var pdfURL:            URL?         = nil
    @Published var isPickerPresented: Bool         = false

    // MARK: Published — Settings
    @Published var splitMode:  SplitMode = .byRange
    @Published var rangeStart: String    = "1"
    @Published var rangeEnd:   String    = "1"

    // MARK: Published — Output
    @Published var isSplitting:   Bool    = false
    @Published var splitURLs:     [URL]   = []
    @Published var showShareSheet: Bool   = false
    @Published var errorMessage:  String? = nil

    // MARK: Computed
    var totalPages: Int { pdfDocument?.pageCount ?? 0 }

    // MARK: - Load
    func loadPDF(url: URL) {
        pdfURL      = url
        pdfDocument = PDFDocument(url: url)
        rangeEnd    = "\(pdfDocument?.pageCount ?? 1)"
    }

    // MARK: - Split
    func splitPDF(completion: @escaping (Bool, String) -> Void) {
        guard let doc = pdfDocument else {
            completion(false, "Please select a PDF file first.")
            return
        }

        isSplitting = true
        splitURLs   = []

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            var outputURLs = [URL]()

            switch self.splitMode {
            case .byRange:
                guard
                    let start = Int(self.rangeStart),
                    let end   = Int(self.rangeEnd),
                    start >= 1, end <= doc.pageCount, start <= end
                else {
                    DispatchQueue.main.async {
                        self.isSplitting = false
                        completion(false, "Invalid page range. Enter values between 1 and \(doc.pageCount).")
                    }
                    return
                }
                let newDoc = PDFDocument()
                for i in (start - 1)..<end {
                    guard let page = doc.page(at: i) else { continue }
                    newDoc.insert(page, at: newDoc.pageCount)
                }
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent("Split_\(start)_to_\(end).pdf")
                if newDoc.write(to: url) { outputURLs.append(url) }

            case .everyPage:
                for i in 0..<doc.pageCount {
                    guard let page = doc.page(at: i) else { continue }
                    let newDoc = PDFDocument()
                    newDoc.insert(page, at: 0)
                    let url = FileManager.default.temporaryDirectory
                        .appendingPathComponent("Page_\(i + 1).pdf")
                    if newDoc.write(to: url) { outputURLs.append(url) }
                }
            }

            DispatchQueue.main.async {
                self.splitURLs      = outputURLs
                self.isSplitting    = false
                self.showShareSheet = !outputURLs.isEmpty
                let msg = outputURLs.isEmpty
                    ? "Split failed. Please try again."
                    : "Split complete! \(outputURLs.count) file(s) created."
                completion(!outputURLs.isEmpty, msg)
            }
        }
    }
}
