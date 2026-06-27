//
//  OpenPDFViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import PDFKit
import Combine

// MARK: - Open PDF ViewModel
final class OpenPDFViewModel: ObservableObject {

    // MARK: Published
    @Published var pdfDocument:       PDFDocument? = nil
    @Published var pdfURL:            URL?         = nil
    @Published var isPickerPresented: Bool         = false
    @Published var isLoading:         Bool         = false
    @Published var currentPage:       Int          = 0
    @Published var totalPages:        Int          = 0
    @Published var zoomScale:         CGFloat      = 1.0

    // MARK: - Load PDF
    func loadPDF(url: URL) {
        isLoading = true
        let didAccess = url.startAccessingSecurityScopedResource()

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
            guard let self else { return }

            guard
                let data = try? Data(contentsOf: url),
                let doc  = PDFDocument(data: data)
            else {
                DispatchQueue.main.async { self.isLoading = false }
                return
            }

            DispatchQueue.main.async {
                self.pdfDocument = doc
                self.pdfURL      = url
                self.totalPages  = doc.pageCount
                self.currentPage = 0
                self.isLoading   = false
            }
        }
    }

    // MARK: - Navigation
    func goToPage(_ page: Int) {
        guard let doc = pdfDocument else { return }
        currentPage = max(0, min(page, doc.pageCount - 1))
    }

    func goToNextPage() { goToPage(currentPage + 1) }
    func goToPreviousPage() { goToPage(currentPage - 1) }
}
