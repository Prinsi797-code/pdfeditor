//
//  PageAdjustViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 18/04/26.
//

import SwiftUI
import PDFKit
import Combine

// MARK: - Page Adjust ViewModel
final class PageAdjustViewModel: ObservableObject {

    // MARK: Published — Input
    @Published var pdfDocument:       PDFDocument? = nil
    @Published var fileName:          String?      = nil
    @Published var isPickerPresented: Bool         = false
    @Published var isProcessing:      Bool         = false

    // MARK: Published — Page Management
    @Published var pageOrder:       [Int]       = []
    @Published var deletedPages:    Set<Int>    = []
    @Published var rotations:       [Int: Int]  = [:]
    @Published var rotateSelection: Set<Int>    = []
    @Published var thumbnails:      [Int: UIImage] = [:]

    // MARK: Published — Output
    @Published var outputURL:      URL?  = nil
    @Published var showShareSheet: Bool  = false

    // MARK: Computed
    var activePageCount: Int { pageOrder.filter { !deletedPages.contains($0) }.count }

    // MARK: - Load
    func loadPDF(url: URL) {
        guard let doc = PDFDocument(url: url) else { return }
        pdfDocument     = doc
        fileName        = url.lastPathComponent
        pageOrder       = Array(0..<doc.pageCount)
        deletedPages    = []
        rotations       = [:]
        rotateSelection = []
        thumbnails      = [:]
        generateThumbnails(for: doc)
    }

    // MARK: - Thumbnails
    private func generateThumbnails(for doc: PDFDocument) {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            for i in 0..<doc.pageCount {
                guard let page = doc.page(at: i) else { continue }
                let bounds = page.bounds(for: .mediaBox)
                let scale  = 80.0 / max(bounds.width, 1)
                let size   = CGSize(width: bounds.width * scale, height: bounds.height * scale)

                let img = UIGraphicsImageRenderer(size: size).image { ctx in
                    UIColor.white.setFill()
                    ctx.fill(CGRect(origin: .zero, size: size))
                    ctx.cgContext.scaleBy(x: scale, y: scale)
                    page.draw(with: .mediaBox, to: ctx.cgContext)
                }
                DispatchQueue.main.async { self?.thumbnails[i] = img }
            }
        }
    }

    // MARK: - Page Order
    func movePage(from source: IndexSet, to destination: Int) {
        pageOrder.move(fromOffsets: source, toOffset: destination)
    }

    // MARK: - Delete Toggle
    func toggleDelete(page: Int) {
        if deletedPages.contains(page) {
            deletedPages.remove(page)
        } else {
            deletedPages.insert(page)
        }
    }

    // MARK: - Rotation Selection
    func toggleRotateSelection(page: Int) {
        if rotateSelection.contains(page) {
            rotateSelection.remove(page)
        } else {
            rotateSelection.insert(page)
        }
    }

    func applyRotation(degrees: Int) {
        for page in rotateSelection {
            rotations[page] = ((rotations[page] ?? 0) + degrees) % 360
        }
        objectWillChange.send()
    }

    // MARK: - Apply & Export
    func applyAdjustments(completion: @escaping (Bool, String) -> Void) {
        guard let doc = pdfDocument else {
            completion(false, "Please select a PDF first.")
            return
        }

        let finalOrder = pageOrder.filter { !deletedPages.contains($0) }
        guard !finalOrder.isEmpty else {
            completion(false, "Cannot delete all pages.")
            return
        }

        isProcessing = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let newDoc = PDFDocument()
            for originalIndex in finalOrder {
                guard let page = doc.page(at: originalIndex)?.copy() as? PDFPage else { continue }
                let rot = self.rotations[originalIndex] ?? 0
                if rot != 0 { page.rotation = rot }
                newDoc.insert(page, at: newDoc.pageCount)
            }

            let outURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("Adjusted_\(Int(Date().timeIntervalSince1970)).pdf")

            DispatchQueue.main.async {
                self.isProcessing = false
                if newDoc.write(to: outURL) {
                    self.outputURL      = outURL
                    self.showShareSheet = true
                    completion(true, "PDF adjusted successfully!")
                } else {
                    completion(false, "Failed to save adjusted PDF.")
                }
            }
        }
    }
}
