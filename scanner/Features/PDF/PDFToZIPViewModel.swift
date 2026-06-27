//
//  PDFToZIPViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import ZIPFoundation
import Combine

// MARK: - PDF To ZIP ViewModel
final class PDFToZIPViewModel: ObservableObject {

    // MARK: Published
    @Published var selectedURLs:      [URL]  = []
    @Published var isPickerPresented: Bool   = false
    @Published var isZipping:         Bool   = false
    @Published var outputURL:         URL?   = nil
    @Published var showShareSheet:    Bool   = false

    // MARK: - File Management
    func addPDF(url: URL) {
        guard !selectedURLs.contains(url) else { return }
        selectedURLs.append(url)
    }

    func removePDF(at index: Int) {
        guard selectedURLs.indices.contains(index) else { return }
        selectedURLs.remove(at: index)
    }

    // MARK: - Create ZIP
    func createZIP(completion: @escaping (Bool, String) -> Void) {
        guard !selectedURLs.isEmpty else {
            completion(false, "Please select at least one PDF file.")
            return
        }

        isZipping = true
        let urls  = selectedURLs

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let fm        = FileManager.default
            let timestamp = Int(Date().timeIntervalSince1970)
            let tempDir   = fm.temporaryDirectory.appendingPathComponent("ZipContents_\(timestamp)", isDirectory: true)
            let zipURL    = fm.temporaryDirectory.appendingPathComponent("PDFs_\(timestamp).zip")

            do {
                try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)

                for url in urls {
                    let accessing = url.startAccessingSecurityScopedResource()
                    defer { if accessing { url.stopAccessingSecurityScopedResource() } }

                    let dest = tempDir.appendingPathComponent(url.lastPathComponent)
                    if fm.fileExists(atPath: dest.path) { try fm.removeItem(at: dest) }
                    try fm.copyItem(at: url, to: dest)
                }

                if fm.fileExists(atPath: zipURL.path) { try fm.removeItem(at: zipURL) }

                try fm.zipItem(at: tempDir, to: zipURL, shouldKeepParent: false)
                try? fm.removeItem(at: tempDir)

                DispatchQueue.main.async {
                    self.outputURL      = zipURL
                    self.isZipping      = false
                    self.showShareSheet = true
                    completion(true, "ZIP created with \(urls.count) file(s)!")
                }

            } catch {
                try? fm.removeItem(at: tempDir)
                DispatchQueue.main.async {
                    self.isZipping = false
                    completion(false, "ZIP creation failed: \(error.localizedDescription)")
                }
            }
        }
    }
}
