//
//  DocumentViewerViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 16/04/26.
//

import SwiftUI
import UIKit
import Combine

// MARK: - Document Viewer ViewModel
final class DocumentViewerViewModel: ObservableObject {

    // MARK: Published State
    @Published var currentPage:    Int    = 0
    @Published var showShareSheet: Bool   = false
    @Published var showOCRSheet:   Bool   = false
    @Published var isOCRLoading:   Bool   = false
    @Published var ocrText:        String = ""
    @Published var shareURL:       URL?   = nil

    // MARK: - Share PDF
    func sharePDF(document: ScannedDocument, vm: DocScannerViewModel) {
        guard let url = vm.generatePDF(from: document) else { return }
        shareURL       = url
        showShareSheet = true
    }

    // MARK: - Save PDF (Export)
    func savePDF(document: ScannedDocument, vm: DocScannerViewModel) {
        guard let url = vm.generatePDF(from: document) else { return }
        let picker = UIDocumentPickerViewController(forExporting: [url])
        presentViewController(picker)
    }

    // MARK: - OCR
    func runOCR(document: ScannedDocument, vm: DocScannerViewModel) {
        guard let image = document.pages.first else { return }
        isOCRLoading = true
        showOCRSheet = true
        vm.performOCR(on: image) { [weak self] text in
            self?.ocrText      = text
            self?.isOCRLoading = false
        }
    }

    // MARK: - Print
    func printDoc(document: ScannedDocument) {
        let printInfo        = UIPrintInfo(dictionary: nil)
        printInfo.jobName    = document.name
        printInfo.outputType = .general
        let printer          = UIPrintInteractionController.shared
        printer.printInfo    = printInfo
        printer.printingItems = document.pages
        printer.present(animated: true)
    }

    // MARK: - Page Label
    func pageLabel(for document: ScannedDocument) -> String {
        "Page \(currentPage + 1) / \(document.pageCount)"
    }

    // MARK: - Private Helper
    private func presentViewController(_ vc: UIViewController) {
        guard
            let scene  = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let window = scene.windows.first(where: { $0.isKeyWindow }),
            let root   = window.rootViewController
        else { return }

        var topVC = root
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        topVC.present(vc, animated: true)
    }
}
