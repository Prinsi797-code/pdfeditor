//
//  MergePDFViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import PDFKit
import Combine

// MARK: - Merge PDF ViewModel
final class MergePDFViewModel: ObservableObject {

    // MARK: Published
    @Published var selectedURLs:      [URL]   = []
    @Published var isPickerPresented: Bool    = false
    @Published var isMerging:         Bool    = false
    @Published var mergedPDFURL:      URL?    = nil
    @Published var showShareSheet:    Bool    = false
    @Published var errorMessage:      String? = nil
    @Published var isWaitingForRewardAd: Bool = false

    private var pendingMergedURL: URL? = nil

    // MARK: - Preload Reward Ad
    func preloadRewardAd() {
        RewardAdManager.shared.loadAd()
    }

    // MARK: - File Management
    func addPDF(url: URL) {
        guard !selectedURLs.contains(url) else { return }
        _ = url.startAccessingSecurityScopedResource()
        selectedURLs.append(url)
    }

    func removePDF(at index: Int) {
        guard selectedURLs.indices.contains(index) else { return }
        selectedURLs[index].stopAccessingSecurityScopedResource()
        selectedURLs.remove(at: index)
    }

    func movePDF(from source: IndexSet, to destination: Int) {
        selectedURLs.move(fromOffsets: source, toOffset: destination)
    }

    // MARK: - Merge
    func mergePDFs(completion: @escaping (Bool, String) -> Void) {
        guard selectedURLs.count >= 2 else {
            completion(false, "Please select at least 2 PDF files to merge.")
            return
        }

        isMerging = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let merged = PDFDocument()

            for url in self.selectedURLs {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }

                guard let doc = PDFDocument(url: url) else {
                    print("⚠️ Could not open PDF: \(url.lastPathComponent)")
                    continue
                }
                for i in 0..<doc.pageCount {
                    guard let page = doc.page(at: i) else { continue }
                    merged.insert(page, at: merged.pageCount)
                }
            }

            guard merged.pageCount > 0 else {
                DispatchQueue.main.async {
                    self.isMerging = false
                    completion(false, "Could not read PDF files. Please try again.")
                }
                return
            }

            let outURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("MergedPDF_\(Int(Date().timeIntervalSince1970)).pdf")

            DispatchQueue.main.async {
                self.isMerging = false

                guard merged.write(to: outURL) else {
                    completion(false, "Failed to save merged PDF. Please try again.")
                    return
                }

                // ✅ FIX: pendingMergedURL set karo, seedha deliver mat karo
                self.pendingMergedURL = outURL
                // ✅ FIX: showRewardAdThenDeliver hi deliver karega — yahan kuch mat karo
                self.showRewardAdThenDeliver(completion: completion)
            }
        }
    }

    // MARK: - Reward Ad → Deliver
    private func showRewardAdThenDeliver(completion: @escaping (Bool, String) -> Void) {
        let config = AdConfigManager.shared

        guard config.rewardAdFlag == .on else {
            // Flag off — seedha file do
            deliverFile(completion: completion)
            return
        }

        isWaitingForRewardAd = true

        RewardAdManager.shared.showAd(
            onRewarded: { [weak self] in
                // ✅ Pura ad dekha — file milegi
                self?.isWaitingForRewardAd = false
                self?.deliverFile(completion: completion)
            },
            onSkipped: { [weak self] in
                // ❌ Ad skip kiya — file nahi milegi
                self?.isWaitingForRewardAd = false
                self?.pendingMergedURL = nil
                completion(false, "Ad poora dekhne par file milegi. Dobara try karein.")
            }
        )
    }

    // MARK: - Final Delivery
    private func deliverFile(completion: @escaping (Bool, String) -> Void) {
        guard let url = pendingMergedURL else {
            completion(false, "Something went wrong. Please try again.")
            return
        }
        mergedPDFURL     = url
        showShareSheet   = true
        pendingMergedURL = nil
        completion(true, "PDFs merged successfully!")
    }
}
