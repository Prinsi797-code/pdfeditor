//
//  PDFToWordView.swift
//  scanner
//
//  Created by Hevin Technoweb on 19/05/26.
//

import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct PDFToWordView: View {

    @State private var selectedURL:  URL?    = nil
    @State private var exportedURL:  URL?    = nil
    @State private var isProcessing: Bool    = false
    @State private var showPicker:   Bool    = false
    @State private var showShare:    Bool    = false
    @State private var errorMsg:     String? = nil
    @State private var progress:     String  = ""
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var didAppear = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.12))
                    .frame(width: 100, height: 100)
                Image(systemName: "doc.text.fill")
                    .font(.system(size: 44))
                    .foregroundColor(.blue)
            }

            Text("PDF to Word")
                .font(.title2).fontWeight(.semibold)

            Text("Extract text from PDF and save as a .docx Word document.")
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

            if !progress.isEmpty {
                Text(progress)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }

            if let err = errorMsg {
                Text(err).font(.system(size: 13)).foregroundColor(.red)
                    .multilineTextAlignment(.center).padding(.horizontal, 32)
            }

            VStack(spacing: 12) {
                Button { showPicker = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                        "screen": "pdf_to_word",
                        "source": "select_file"
                    ])
                } label: {
                    Label("Select PDF", systemImage: "folder.fill")
                        .fontWeight(.semibold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.blue).cornerRadius(14)
                }

                if selectedURL != nil {
                    Button { convertPDFToWord() } label: {
                        Group {
                            if isProcessing {
                                ProgressView().tint(.white)
                            } else {
                                Label("Convert to Word", systemImage: "arrow.right.circle.fill")
                                    .fontWeight(.semibold).foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.indigo).cornerRadius(14)
                    }
                    .disabled(isProcessing)
                }

                if exportedURL != nil {
                    Button { showShare = true } label: {
                        Label("Share .docx", systemImage: "square.and.arrow.up")
                            .fontWeight(.semibold).foregroundColor(.indigo)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(Color.indigo.opacity(0.1)).cornerRadius(14)
                    }
                }
            }
            .padding(.horizontal, 32)

            Spacer()
        }
        .navigationTitle("PDF to Word")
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
            AnalyticsManager.shared.logScreen("pdf_to_word_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .sheet(isPresented: $showPicker) {
            DocumentPickerView(contentTypes: [.pdf]) { url in
                selectedURL = url; exportedURL = nil; errorMsg = nil; progress = ""
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = exportedURL { ShareSheet(items: [url]) }
        }
    }

    private func convertPDFToWord() {
        guard let url = selectedURL else { return }
        isProcessing = true; errorMsg = nil
        progress = "Extracting text..."
        
        AnalyticsManager.shared.logEvent("pdf_to_word_started", params: [
            "file_name": url.lastPathComponent
        ])

        DispatchQueue.global(qos: .userInitiated).async {
            let result = PDFWordConverter.convert(url: url) { msg in
                DispatchQueue.main.async { progress = msg }
            }
            DispatchQueue.main.async {
                isProcessing = false; progress = ""
                switch result {
                case .success(let u): exportedURL = u
                    AnalyticsManager.shared.logEvent("pdf_to_word_completed", params: [
                        "success": true
                    ])
                case .failure(let e): errorMsg    = e.localizedDescription
                    AnalyticsManager.shared.logEvent("pdf_to_word_completed", params: [
                        "success": false,
                        "error": e.localizedDescription
                    ])
                }
            }
        }
    }
}

// MARK: - PDF → Word Converter
struct PDFWordConverter {
    static func convert(url: URL, onProgress: @escaping (String) -> Void) -> Result<URL, Error> {
        guard url.startAccessingSecurityScopedResource() else {
            return .failure(NSError(domain: "Access", code: 0,
                userInfo: [NSLocalizedDescriptionKey: "File access denied"]))
        }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let pdf = PDFDocument(url: url) else {
            return .failure(NSError(domain: "PDF", code: 0,
                userInfo: [NSLocalizedDescriptionKey: "Could not open PDF"]))
        }

        onProgress("Reading pages...")

        var allText = ""
        for i in 0..<pdf.pageCount {
            onProgress("Processing page \(i + 1) of \(pdf.pageCount)...")
            if let page = pdf.page(at: i),
               let text = page.string {
                allText += "--- Page \(i + 1) ---\n\n"
                allText += text
                allText += "\n\n"
            }
        }

        onProgress("Building .docx file...")

        let docx = buildDOCX(text: allText, title: url.deletingPathExtension().lastPathComponent)

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(url.deletingPathExtension().lastPathComponent).docx")

        do {
            try docx.write(to: outURL)
            return .success(outURL)
        } catch {
            return .failure(error)
        }
    }

    // MARK: - Build minimal valid .docx (ZIP + XML)
    private static func buildDOCX(text: String, title: String) -> Data {

        let escapedText = text
            .replacingOccurrences(of: "&",  with: "&amp;")
            .replacingOccurrences(of: "<",  with: "&lt;")
            .replacingOccurrences(of: ">",  with: "&gt;")

        let paragraphs = escapedText.components(separatedBy: "\n")
        var paraXML = ""
        for para in paragraphs {
            let trimmed = para.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("--- Page") {
            
                paraXML += """
                <w:p><w:pPr><w:jc w:val="center"/></w:pPr>
                <w:r><w:rPr><w:b/><w:color w:val="4472C4"/></w:rPr>
                <w:t xml:space="preserve">\(trimmed)</w:t></w:r></w:p>
                """
            } else if trimmed.isEmpty {
                paraXML += "<w:p><w:r><w:t></w:t></w:r></w:p>"
            } else {
                paraXML += """
                <w:p><w:r><w:rPr><w:sz w:val="22"/></w:rPr>
                <w:t xml:space="preserve">\(trimmed)</w:t></w:r></w:p>
                """
            }
        }

        let documentXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:document xmlns:wpc="http://schemas.microsoft.com/office/word/2010/wordprocessingCanvas"
            xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
          <w:body>
            <w:p><w:pPr><w:jc w:val="center"/></w:pPr>
              <w:r><w:rPr><w:b/><w:sz w:val="32"/></w:rPr>
              <w:t>\(title)</w:t></w:r>
            </w:p>
            \(paraXML)
            <w:sectPr>
              <w:pgSz w:w="12240" w:h="15840"/>
              <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440"/>
            </w:sectPr>
          </w:body>
        </w:document>
        """

        let contentTypes = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml"  ContentType="application/xml"/>
          <Override PartName="/word/document.xml"
            ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
        </Types>
        """

        let relsXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument"
            Target="word/document.xml"/>
        </Relationships>
        """

        let wordRelsXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
        </Relationships>
        """

        return createZIPPublic(files: [
            "[Content_Types].xml":         contentTypes,
            "_rels/.rels":                  relsXML,
            "word/document.xml":            documentXML,
            "word/_rels/document.xml.rels": wordRelsXML
        ])
    }

    // MARK: - Minimal ZIP writer
//    private static func createZIP(files: [String: String]) -> Data {
    static func createZIPPublic(files: [String: String]) -> Data {
        var zipData = Data()
        var centralDirectory = Data()
        var offsets: [UInt32] = []

        for (filename, content) in files {
            let fileData    = content.data(using: .utf8) ?? Data()
            let nameData    = filename.data(using: .utf8) ?? Data()
            let crc         = crc32(fileData)
            let offset      = UInt32(zipData.count)
            offsets.append(offset)

            var lf = Data()
            lf.append(contentsOf: [0x50,0x4B,0x03,0x04])
            lf.append(uint16LE: 20)
            lf.append(uint16LE: 0)
            lf.append(uint16LE: 0)
            lf.append(uint16LE: 0)
            lf.append(uint16LE: 0)
            lf.append(uint32LE: crc)
            lf.append(uint32LE: UInt32(fileData.count))
            lf.append(uint32LE: UInt32(fileData.count))
            lf.append(uint16LE: UInt16(nameData.count))
            lf.append(uint16LE: 0)
            lf.append(nameData)
            lf.append(fileData)
            zipData.append(lf)

            // Central directory entry
            var cd = Data()
            cd.append(contentsOf: [0x50,0x4B,0x01,0x02])
            cd.append(uint16LE: 20)
            cd.append(uint16LE: 20)
            cd.append(uint16LE: 0)
            cd.append(uint16LE: 0)
            cd.append(uint16LE: 0)
            cd.append(uint16LE: 0)
            cd.append(uint32LE: crc)
            cd.append(uint32LE: UInt32(fileData.count))
            cd.append(uint32LE: UInt32(fileData.count))
            cd.append(uint16LE: UInt16(nameData.count))
            cd.append(uint16LE: 0)
            cd.append(uint16LE: 0)
            cd.append(uint16LE: 0)
            cd.append(uint16LE: 0)
            cd.append(uint32LE: 0)
            cd.append(uint32LE: offset)
            cd.append(nameData)
            centralDirectory.append(cd)
        }

        let cdOffset = UInt32(zipData.count)
        let cdSize   = UInt32(centralDirectory.count)
        zipData.append(centralDirectory)

        // End of central directory
        var eocd = Data()
        eocd.append(contentsOf: [0x50,0x4B,0x05,0x06])
        eocd.append(uint16LE: 0)
        eocd.append(uint16LE: 0)
        eocd.append(uint16LE: UInt16(files.count))
        eocd.append(uint16LE: UInt16(files.count))
        eocd.append(uint32LE: cdSize)
        eocd.append(uint32LE: cdOffset)
        eocd.append(uint16LE: 0)
        zipData.append(eocd)

        return zipData
    }

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1
            }
        }
        return crc ^ 0xFFFFFFFF
    }
}

// MARK: - Data extensions for ZIP
private extension Data {
    mutating func append(uint16LE value: UInt16) {
        var v = value.littleEndian
        append(Data(bytes: &v, count: 2))
    }
    mutating func append(uint32LE value: UInt32) {
        var v = value.littleEndian
        append(Data(bytes: &v, count: 4))
    }
}
