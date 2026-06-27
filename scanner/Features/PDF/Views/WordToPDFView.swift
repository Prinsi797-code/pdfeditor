//
//  WordToPDFView.swift
//  scanner
//
//  Created by Hevin Technoweb on 19/05/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct WordToPDFView: View {

    @State private var selectedURL:  URL?    = nil
    @State private var exportedURL:  URL?    = nil
    @State private var isProcessing: Bool    = false
    @State private var showPicker:   Bool    = false
    @State private var showShare:    Bool    = false
    @State private var errorMsg:     String? = nil
    @Environment(\.dismiss) private var dismiss
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var didAppear = false
    

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.indigo.opacity(0.12))
                    .frame(width: 100, height: 100)
                Image(systemName: "doc.fill")
                    .font(.system(size: 44))
                    .foregroundColor(.indigo)
            }

            Text("Word to PDF")
                .font(.title2).fontWeight(.semibold)

            Text("Select a Word (.docx) file to convert it into a PDF document.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            if let url = selectedURL {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    Text(url.lastPathComponent)
                        .font(.system(size: 13))
                        .lineLimit(1).truncationMode(.middle)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal, 32)
            }

            if let err = errorMsg {
                Text(err).font(.system(size: 13)).foregroundColor(.red)
                    .multilineTextAlignment(.center).padding(.horizontal, 32)
            }

            VStack(spacing: 12) {
                Button { showPicker = true
                    AnalyticsManager.shared.logEvent("word_add_tapped", params: [
                        "screen": "word_to_pdf",
                        "source": "select_file"
                    ])
                } label: {
                    Label("Select Word File", systemImage: "folder.fill")
                        .fontWeight(.semibold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.indigo).cornerRadius(14)
                }

                if selectedURL != nil {
                    Button {
                        AnalyticsManager.shared.logEvent("word_to_pdf_started", params: [
                                "file_name": selectedURL?.lastPathComponent ?? ""
                            ])
                        convertWordToPDF() } label: {
                        Group {
                            if isProcessing {
                                ProgressView().tint(.white)
                            } else {
                                Label("Convert to PDF", systemImage: "arrow.right.circle.fill")
                                    .fontWeight(.semibold).foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.blue).cornerRadius(14)
                    }
                    .disabled(isProcessing)
                }

                if exportedURL != nil {
                    Button { showShare = true } label: {
                        Label("Share PDF", systemImage: "square.and.arrow.up")
                            .fontWeight(.semibold).foregroundColor(.blue)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(Color.blue.opacity(0.1)).cornerRadius(14)
                    }
                }
            }
            .padding(.horizontal, 32)

            Spacer()
        }
        .navigationTitle("Word to PDF")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    ScreenInterAd.pdfToolsMore.handleBack(using: interLoader, dismiss: dismiss)
                } label: {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            guard !didAppear else { return }
            didAppear = true
            AnalyticsManager.shared.logScreen("word_to_pdf_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .sheet(isPresented: $showPicker) {
            DocumentPickerView(contentTypes: [
                UTType(filenameExtension: "docx") ?? .data,
                UTType(filenameExtension: "doc")  ?? .data
            ]) { url in
                selectedURL = url; exportedURL = nil; errorMsg = nil
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = exportedURL { ShareSheet(items: [url]) }
        }
    }

    private func convertWordToPDF() {
        guard let url = selectedURL else { return }
        isProcessing = true; errorMsg = nil

        DispatchQueue.global(qos: .userInitiated).async {
            let result = WordPDFConverter.convert(url: url)
            DispatchQueue.main.async {
                isProcessing = false
                switch result {
                case .success(let u): exportedURL = u
                    AnalyticsManager.shared.logEvent("word_to_pdf_completed", params: ["success": true])

                case .failure(let e): errorMsg    = e.localizedDescription
                    AnalyticsManager.shared.logEvent("word_to_pdf_completed", params: [
                            "success": false, "error": e.localizedDescription
                        ])
                }
            }
        }
    }
}

// MARK: - Word → PDF Converter
struct WordPDFConverter {
    static func convert(url: URL) -> Result<URL, Error> {
        guard url.startAccessingSecurityScopedResource() else {
            return .failure(NSError(domain: "Access", code: 0,
                userInfo: [NSLocalizedDescriptionKey: "File access denied"]))
        }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let data = try? Data(contentsOf: url) else {
            return .failure(NSError(domain: "Read", code: 0,
                userInfo: [NSLocalizedDescriptionKey: "File read failed"]))
        }

        let text = extractTextFromDOCX(data: data,
                                       filename: url.deletingPathExtension().lastPathComponent)

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(url.deletingPathExtension().lastPathComponent).pdf")

        let pageW:  CGFloat = 595.2
        let pageH:  CGFloat = 841.8
        let margin: CGFloat = 54

        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH)
        )

        do {
            try renderer.writePDF(to: outURL) { ctx in
                ctx.beginPage()
                var y = margin

                let titleAttrs: [NSAttributedString.Key: Any] = [
                    .font:            UIFont.boldSystemFont(ofSize: 18),
                    .foregroundColor: UIColor.black
                ]
                let bodyAttrs: [NSAttributedString.Key: Any] = [
                    .font:            UIFont.systemFont(ofSize: 11),
                    .foregroundColor: UIColor.darkGray
                ]

                let title = url.deletingPathExtension().lastPathComponent as NSString
                title.draw(at: CGPoint(x: margin, y: y), withAttributes: titleAttrs)
                y += 30

                // Divider
                UIColor.systemBlue.setFill()
                UIRectFill(CGRect(x: margin, y: y, width: pageW - margin * 2, height: 2))
                y += 12

                let paragraphs = text.components(separatedBy: "\n")
                let maxWidth   = pageW - margin * 2

                for para in paragraphs {
                    let ns       = para as NSString
                    let textRect = CGRect(x: margin, y: y, width: maxWidth, height: .greatestFiniteMagnitude)
                    let size     = ns.boundingRect(with: textRect.size,
                                                   options: .usesLineFragmentOrigin,
                                                   attributes: bodyAttrs,
                                                   context: nil).size

                    if y + size.height > pageH - margin {
                        ctx.beginPage()
                        y = margin
                    }

                    ns.draw(in: CGRect(x: margin, y: y, width: maxWidth, height: size.height),
                            withAttributes: bodyAttrs)
                    y += size.height + 4
                }
            }
            return .success(outURL)
        } catch {
            return .failure(error)
        }
    }

    // MARK: - DOCX text extractor (ZIP parse)
    private static func extractTextFromDOCX(data: Data, filename: String) -> String {
        guard let content = String(data: data, encoding: .utf8) ??
                            String(data: data, encoding: .isoLatin1) else {
            return "Could not read document content.\nFilename: \(filename)"
        }

        var result = ""
        var searchRange = content.startIndex..<content.endIndex

        while let openRange = content.range(of: "<w:t", range: searchRange) {
            guard let closeTag = content.range(of: ">", range: openRange.upperBound..<content.endIndex),
                  let closeW  = content.range(of: "</w:t>", range: closeTag.upperBound..<content.endIndex)
            else { break }

            let text = String(content[closeTag.upperBound..<closeW.lowerBound])
            result  += text
            searchRange = closeW.upperBound..<content.endIndex
        }

        return result.isEmpty
            ? "No readable text found in this document.\nFilename: \(filename)"
            : result
    }
}
