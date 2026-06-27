//
//  DocumentViewerView.swift
//  scanner
//
//  Created by Hevin Technoweb on 16/04/26.
//

import SwiftUI

struct DocumentViewerView: View {
    @EnvironmentObject var vm: DocScannerViewModel
    let document: ScannedDocument
    let folder: DocFolder

    @State private var currentPage = 0
    @State private var showShareSheet = false
    @State private var shareURL: URL? = nil
    @State private var showOCRSheet = false
    @State private var ocrText = ""
    @State private var isOCRLoading = false

    
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(document.name)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                    
                    Text("\(document.pageCount) page\(document.pageCount > 1 ? "s" : "")")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color(.systemGray6))


            if !document.pages.isEmpty {
                TabView(selection: $currentPage) {
                    ForEach(document.pages.indices, id: \.self) { i in
                        Image(uiImage: document.pages[i])
                            .resizable()
                            .scaledToFit()
                            .padding()
                            .tag(i)
                    }
                }
                .tabViewStyle(.page)
                .background(Color(.secondarySystemBackground))
            } else {
                Color(.secondarySystemBackground)
                    .overlay(
                        VStack {
                            Image(systemName: "doc.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.gray)
                            Text("No pages")
                                .foregroundColor(.gray)
                        }
                    )
            }

            if document.pageCount > 1 {
                Text("Page \(currentPage + 1) / \(document.pageCount)")
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .padding(.vertical, 8)
            }

            HStack(spacing: 0) {
                viewerAction(icon: "square.and.arrow.up", label: "Share") { sharePDF() }
                viewerAction(icon: "arrow.down.doc", label: "Save PDF") { savePDF() }
                viewerAction(icon: "text.viewfinder", label: "OCR") { runOCR() }
                viewerAction(icon: "printer", label: "Print") { printDoc() }
            }
            .background(Color(.systemBackground))
            .overlay(Divider(), alignment: .top)
        }
        .navigationTitle(document.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let url = shareURL {
                ShareSheet(items: [url])
            }
        }
        .sheet(isPresented: $showOCRSheet) {
            OCRResultView(text: ocrText, isLoading: isOCRLoading)
        }
    }

    func viewerAction(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(.blue)
                Text(label)
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }

    func sharePDF() {
        guard let url = vm.generatePDF(from: document) else {
            print("❌ generatePDF returned nil")
            return
        }

        let activityVC = UIActivityViewController(
            activityItems: [url],
            applicationActivities: nil
        )

        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = UIApplication.shared
                .connectedScenes
                .compactMap { ($0 as? UIWindowScene)?.keyWindow }
                .first?.rootViewController?.view
            popover.sourceRect = CGRect(x: UIScreen.main.bounds.midX,
                                        y: UIScreen.main.bounds.midY,
                                        width: 0, height: 0)
            popover.permittedArrowDirections = []
        }

        UIApplication.shared
            .connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first?
            .present(activityVC, animated: true)
    }   
    
    func savePDF() {
        guard let url = vm.generatePDF(from: document) else { return }
        let picker = UIDocumentPickerViewController(forExporting: [url])
        UIApplication.shared.windows.first?.rootViewController?.present(picker, animated: true)
    }
    
    func runOCR() {
        guard let image = document.pages.first else { return }
        isOCRLoading = true
        showOCRSheet = true
        vm.performOCR(on: image) { text in
            ocrText = text
            isOCRLoading = false
            isOCRLoading = false
        }
    }

    func printDoc() {
        let printInfo = UIPrintInfo(dictionary: nil)
        printInfo.jobName = document.name
        printInfo.outputType = .general
        let printer = UIPrintInteractionController.shared
        printer.printInfo = printInfo
        printer.printingItems = document.pages
        printer.present(animated: true)
    }
}

