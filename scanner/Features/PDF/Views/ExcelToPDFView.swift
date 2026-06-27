//
//  ExcelToPDFView.swift
//  scanner
//
//  Created by Hevin Technoweb on 19/05/26.
//

import SwiftUI
import UniformTypeIdentifiers
import Compression   // zlib ki jagah Apple's Compression framework use karenge

struct ExcelToPDFView: View {

    @State private var selectedURL:  URL?    = nil
    @State private var exportedURL:  URL?    = nil
    @State private var isProcessing: Bool    = false
    @State private var showPicker:   Bool    = false
    @State private var showShare:    Bool    = false
    @State private var errorMsg:     String? = nil
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var didAppear = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // Icon
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.12))
                    .frame(width: 100, height: 100)
                Image(systemName: "tablecells.fill")
                    .font(.system(size: 44))
                    .foregroundColor(.green)
            }

            Text("Excel to PDF")
                .font(.title2).fontWeight(.semibold)

            Text("Select an Excel (.xlsx) file to convert it into a PDF document.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            // Selected file name
            if let url = selectedURL {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    Text(url.lastPathComponent)
                        .font(.system(size: 13))
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal, 32)
            }

            if let err = errorMsg {
                Text(err)
                    .font(.system(size: 13))
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            // Buttons
            VStack(spacing: 12) {
                Button {
                    showPicker = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                        "screen": "excel_to_pdf",
                        "source": "select_file"
                    ])
                } label: {
                    Label("Select Excel File", systemImage: "folder.fill")
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.green)
                        .cornerRadius(14)
                }

                if selectedURL != nil {
                    Button {
                        AnalyticsManager.shared.logEvent("excel_to_pdf_started", params: [
                            "file_name": selectedURL?.lastPathComponent ?? ""
                        ])
                        convertExcelToPDF()
                    } label: {
                        Group {
                            if isProcessing {
                                ProgressView().tint(.white)
                            } else {
                                Label("Convert to PDF", systemImage: "arrow.right.circle.fill")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .cornerRadius(14)
                    }
                    .disabled(isProcessing)
                }

                if exportedURL != nil {
                    Button {
                        showShare = true
                    } label: {
                        Label("Share PDF", systemImage: "square.and.arrow.up")
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(14)
                    }
                }
            }
            .padding(.horizontal, 32)

            Spacer()
        }
        .navigationTitle("Excel to PDF")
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
            AnalyticsManager.shared.logScreen("excel_to_pdf_screen")
            ScreenInterAd.pdfToolsMore.load(using: interLoader)
        }
        .sheet(isPresented: $showPicker) {
            DocumentPickerView(contentTypes: [
                UTType(filenameExtension: "xlsx") ?? .data,
                UTType(filenameExtension: "xls")  ?? .data
            ]) { url in
                selectedURL  = url
                exportedURL  = nil
                errorMsg     = nil
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = exportedURL { ShareSheet(items: [url]) }
        }
    }

    // MARK: - Convert
    private func convertExcelToPDF() {
        guard let url = selectedURL else { return }
        isProcessing = true
        errorMsg     = nil

        DispatchQueue.global(qos: .userInitiated).async {
            let result = ExcelPDFConverter.convert(url: url)
            DispatchQueue.main.async {
                isProcessing = false
                switch result {
                case .success(let pdfURL): exportedURL = pdfURL
                    AnalyticsManager.shared.logEvent("excel_to_pdf_completed", params: [
                      "success": true
                    ])
                case .failure(let err):    errorMsg    = err.localizedDescription
                    
                    AnalyticsManager.shared.logEvent("excel_to_pdf_completed", params: [
                       "success": false,
                       "error": err.localizedDescription
                    ])
                }
            }
        }
    }
}

// MARK: - Excel PDF Converter Helper
struct ExcelPDFConverter {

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

        let rows = parseXLSX(data: data, fileURL: url)

        guard !rows.isEmpty else {
            return .failure(NSError(domain: "Parse", code: 0,
                userInfo: [NSLocalizedDescriptionKey: "No data found in Excel file"]))
        }

        return generatePDF(rows: rows, fileName: url.deletingPathExtension().lastPathComponent)
    }

    // MARK: - XLSX Parser
    private static func parseXLSX(data: Data, fileURL: URL) -> [[String]] {
        let tempDir  = FileManager.default.temporaryDirectory
        let zipURL   = tempDir.appendingPathComponent(UUID().uuidString + ".zip")
        let unzipDir = tempDir.appendingPathComponent(UUID().uuidString)

        do {
            try data.write(to: zipURL)
            try FileManager.default.createDirectory(at: unzipDir, withIntermediateDirectories: true)
        } catch {
            return fallbackRows(fileURL: fileURL, data: data)
        }

        defer {
            try? FileManager.default.removeItem(at: zipURL)
            try? FileManager.default.removeItem(at: unzipDir)
        }

        guard unzipManual(zipURL: zipURL, to: unzipDir) else {
            return fallbackRows(fileURL: fileURL, data: data)
        }

        // Shared strings
        var sharedStrings: [String] = []
        let sharedStringsURL = unzipDir
            .appendingPathComponent("xl")
            .appendingPathComponent("sharedStrings.xml")

        if let ssData = try? Data(contentsOf: sharedStringsURL),
           let ssXML  = String(data: ssData, encoding: .utf8) {
            sharedStrings = parseSharedStrings(xml: ssXML)
        }

        // Sheet1
        let sheet1URL = unzipDir
            .appendingPathComponent("xl")
            .appendingPathComponent("worksheets")
            .appendingPathComponent("sheet1.xml")

        guard let sheetData = try? Data(contentsOf: sheet1URL),
              let sheetXML  = String(data: sheetData, encoding: .utf8) else {
            return fallbackRows(fileURL: fileURL, data: data)
        }

        let rows = parseSheetXML(xml: sheetXML, sharedStrings: sharedStrings)
        return rows.isEmpty ? fallbackRows(fileURL: fileURL, data: data) : rows
    }

    // MARK: - Manual ZIP Reader
    private static func unzipManual(zipURL: URL, to destURL: URL) -> Bool {
        guard let data = try? Data(contentsOf: zipURL) else { return false }
        let bytes = [UInt8](data)
        let count = bytes.count
        var i     = 0
        var found = false

        while i + 30 < count {
            guard bytes[i]     == 0x50,
                  bytes[i + 1] == 0x4B,
                  bytes[i + 2] == 0x03,
                  bytes[i + 3] == 0x04 else { i += 1; continue }

            let compression = UInt16(bytes[i + 8]) | (UInt16(bytes[i + 9]) << 8)
            let compSize    = Int(UInt32(bytes[i + 18]) | (UInt32(bytes[i + 19]) << 8) |
                                  (UInt32(bytes[i + 20]) << 16) | (UInt32(bytes[i + 21]) << 24))
            let uncompSize  = Int(UInt32(bytes[i + 22]) | (UInt32(bytes[i + 23]) << 8) |
                                  (UInt32(bytes[i + 24]) << 16) | (UInt32(bytes[i + 25]) << 24))
            let nameLen     = Int(UInt16(bytes[i + 26]) | (UInt16(bytes[i + 27]) << 8))
            let extraLen    = Int(UInt16(bytes[i + 28]) | (UInt16(bytes[i + 29]) << 8))

            let nameStart   = i + 30
            let nameEnd     = nameStart + nameLen
            let dataStart   = nameEnd + extraLen
            let dataEnd     = dataStart + compSize

            guard nameEnd <= count, dataEnd <= count else { i += 1; continue }

            let fileName = String(bytes: Array(bytes[nameStart..<nameEnd]), encoding: .utf8) ?? ""

            let needed = [
                "xl/sharedStrings.xml",
                "xl/worksheets/sheet1.xml",
                "xl/worksheets/sheet2.xml",
                "xl/worksheets/sheet3.xml"
            ]

            if needed.contains(fileName) {
                let compressedData = Data(bytes[dataStart..<dataEnd])
                let fileData: Data?

                if compression == 0 {
                    fileData = compressedData
                } else if compression == 8 {
                    fileData = decompressDeflate(data: compressedData, expectedSize: uncompSize)
                } else {
                    fileData = nil
                }

                if let fd = fileData {
                    let outURL = destURL.appendingPathComponent(fileName)
                    let dir    = outURL.deletingLastPathComponent()
                    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                    try? fd.write(to: outURL)
                    found = true
                }
            }

            i = dataEnd
        }
        return found
    }

    // MARK: - Deflate Decompression (Apple Compression — no zlib needed)
    private static func decompressDeflate(data: Data, expectedSize: Int) -> Data? {
        guard !data.isEmpty else { return nil }

        let bufferSize = max(expectedSize, data.count * 8, 4096)
        var outputBuffer = [UInt8](repeating: 0, count: bufferSize)

        let result: Int = data.withUnsafeBytes { inputPtr -> Int in
            guard let baseAddress = inputPtr.baseAddress else { return 0 }
            return compression_decode_buffer(
                &outputBuffer,
                bufferSize,
                baseAddress.assumingMemoryBound(to: UInt8.self),
                data.count,
                nil,
                COMPRESSION_ZLIB
            )
        }

        guard result > 0 else { return nil }
        return Data(outputBuffer[0..<result])
    }

    // MARK: - Shared Strings Parser
    private static func parseSharedStrings(xml: String) -> [String] {
        var strings: [String] = []
        var search  = xml.startIndex..<xml.endIndex

        while let tOpen = xml.range(of: "<t", range: search) {
            guard let tagClose = xml.range(of: ">",    range: tOpen.upperBound..<xml.endIndex),
                  let tClose  = xml.range(of: "</t>", range: tagClose.upperBound..<xml.endIndex)
            else { break }

            let text = String(xml[tagClose.upperBound..<tClose.lowerBound])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            strings.append(text)
            search = tClose.upperBound..<xml.endIndex
        }
        return strings
    }

    // MARK: - Sheet XML Parser
    private static func parseSheetXML(xml: String, sharedStrings: [String]) -> [[String]] {
        var rows:       [[String]] = []
        var currentRow: [String]  = []
        var maxCol                 = 0
        var search                 = xml.startIndex..<xml.endIndex

        while let rowOpen = xml.range(of: "<row ", range: search) ??
                            xml.range(of: "<row>", range: search) {

            guard let rowClose = xml.range(of: "</row>", range: rowOpen.upperBound..<xml.endIndex)
            else { break }

            let rowContent = String(xml[rowOpen.upperBound..<rowClose.lowerBound])
            currentRow     = []

            var cellSearch = rowContent.startIndex..<rowContent.endIndex

            while let cOpen = rowContent.range(of: "<c ", range: cellSearch) ??
                              rowContent.range(of: "<c>", range: cellSearch) {

                guard let cClose = rowContent.range(of: "</c>",
                                                     range: cOpen.upperBound..<rowContent.endIndex)
                else { break }

                let cellContent = String(rowContent[cOpen.upperBound..<cClose.lowerBound])

                var colIndex = currentRow.count
                let maxOffset = rowContent.distance(from: cOpen.upperBound, to: rowContent.endIndex)
                let snippetEnd = rowContent.index(cOpen.upperBound, offsetBy: min(80, maxOffset))
                let snippet    = String(rowContent[cOpen.upperBound..<snippetEnd])
                if let rAttr   = extractAttr(from: snippet, attr: "r") {
                    colIndex = columnIndex(from: rAttr)
                }

                // Type
                let typeStr = extractAttr(from: cellContent, attr: "t") ?? ""

                // Value
                var value = ""
                if let vOpen  = cellContent.range(of: "<v>"),
                   let vClose = cellContent.range(of: "</v>") {
                    let raw = String(cellContent[vOpen.upperBound..<vClose.lowerBound])
                    if typeStr == "s" {
                        if let idx = Int(raw), idx < sharedStrings.count {
                            value = sharedStrings[idx]
                        }
                    } else if typeStr == "b" {
                        value = raw == "1" ? "TRUE" : "FALSE"
                    } else {
                        // Number — decimal cleanup
                        if let d = Double(raw) {
                            value = d.truncatingRemainder(dividingBy: 1) == 0
                                ? String(Int(d))
                                : String(format: "%.2f", d)
                        } else {
                            value = raw
                        }
                    }
                } else if let isOpen  = cellContent.range(of: "<is>"),
                          let tOpen2  = cellContent.range(of: "<t>",
                                                           range: isOpen.upperBound..<cellContent.endIndex),
                          let tClose2 = cellContent.range(of: "</t>",
                                                           range: tOpen2.upperBound..<cellContent.endIndex) {
                    value = String(cellContent[tOpen2.upperBound..<tClose2.lowerBound])
                }

                // Gap fill for empty cells
                while currentRow.count < colIndex { currentRow.append("") }
                currentRow.append(value)

                cellSearch = cClose.upperBound..<rowContent.endIndex
            }

            if !currentRow.isEmpty {
                maxCol = max(maxCol, currentRow.count)
                rows.append(currentRow)
            }

            search = rowClose.upperBound..<xml.endIndex
        }

        // Equalize row widths
        return rows.map { row in
            var r = row
            while r.count < maxCol { r.append("") }
            return r
        }
    }

    // MARK: - Column letter → zero-based index (A→0, B→1, AA→26)
    private static func columnIndex(from ref: String) -> Int {
        let letters = ref.prefix(while: { $0.isLetter }).uppercased()
        var index   = 0
        for ch in letters {
            index = index * 26 + Int(ch.asciiValue! - 64)
        }
        return index - 1
    }

    // MARK: - XML attribute extractor
    private static func extractAttr(from str: String, attr: String) -> String? {
        for quote: Character in ["\"", "'"] {
            let pattern = "\(attr)=\(quote)"
            guard let start = str.range(of: pattern) else { continue }
            guard let end   = str.range(of: String(quote),
                                         range: start.upperBound..<str.endIndex) else { continue }
            return String(str[start.upperBound..<end.lowerBound])
        }
        return nil
    }

    // MARK: - Fallback
    private static func fallbackRows(fileURL: URL, data: Data) -> [[String]] {
        return [
            ["File Name", "File Size", "Note"],
            [fileURL.lastPathComponent,
             ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file),
             "Could not parse Excel data. Use .xlsx format."]
        ]
    }

    // MARK: - PDF Generator
    private static func generatePDF(rows: [[String]], fileName: String) -> Result<URL, Error> {
        let pageW:   CGFloat = 841.8   // A4 Landscape
        let pageH:   CGFloat = 595.2
        let margin:  CGFloat = 30
        let rowH:    CGFloat = 24
        let colCount = rows.first?.count ?? 1
        let colW     = (pageW - margin * 2) / CGFloat(colCount)

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("Excel_\(Int(Date().timeIntervalSince1970)).pdf")

        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH)
        )

        do {
            try renderer.writePDF(to: outURL) { ctx in
                ctx.beginPage()
                var y = margin + 20

                // Title
                let titleAttrs: [NSAttributedString.Key: Any] = [
                    .font:            UIFont.boldSystemFont(ofSize: 13),
                    .foregroundColor: UIColor(red: 0.12, green: 0.24, blue: 0.49, alpha: 1)
                ]
                (fileName as NSString).draw(at: CGPoint(x: margin, y: margin - 4),
                                             withAttributes: titleAttrs)

                for (rowIdx, row) in rows.enumerated() {
                    if y + rowH > pageH - margin {
                        ctx.beginPage()
                        y = margin + 20
                        if let header = rows.first {
                            drawRow(header, y: margin, colW: colW, rowH: rowH,
                                    margin: margin, rowIdx: 0, pageW: pageW)
                            y = margin + rowH
                        }
                    }
                    drawRow(row, y: y, colW: colW, rowH: rowH,
                            margin: margin, rowIdx: rowIdx, pageW: pageW)
                    y += rowH
                }
            }
            return .success(outURL)
        } catch {
            return .failure(error)
        }
    }

    // MARK: - Draw single row
    private static func drawRow(_ row: [String],
                                 y: CGFloat,
                                 colW: CGFloat,
                                 rowH: CGFloat,
                                 margin: CGFloat,
                                 rowIdx: Int,
                                 pageW: CGFloat) {
        let rowRect = CGRect(x: margin, y: y, width: pageW - margin * 2, height: rowH)

        if rowIdx == 0 {
            UIColor(red: 0.17, green: 0.35, blue: 0.65, alpha: 1).setFill()
        } else if rowIdx.isMultiple(of: 2) {
            UIColor(red: 0.93, green: 0.95, blue: 0.98, alpha: 1).setFill()
        } else {
            UIColor.white.setFill()
        }
        UIRectFill(rowRect)

        UIColor(white: 0.80, alpha: 1).setStroke()
        UIRectFrame(rowRect)

        let textAttrs: [NSAttributedString.Key: Any] = rowIdx == 0
            ? [.font: UIFont.boldSystemFont(ofSize: 9),   .foregroundColor: UIColor.white]
            : [.font: UIFont.systemFont(ofSize: 8.5),     .foregroundColor: UIColor.darkGray]

        for (colIdx, cell) in row.enumerated() {
            if colIdx > 0 {
                let divX = margin + CGFloat(colIdx) * colW
                UIColor(white: 0.75, alpha: 1).setStroke()
                let path = UIBezierPath()
                path.move(to:    CGPoint(x: divX, y: y))
                path.addLine(to: CGPoint(x: divX, y: y + rowH))
                path.lineWidth = 0.5
                path.stroke()
            }

            let cellRect = CGRect(
                x:      margin + CGFloat(colIdx) * colW + 4,
                y:      y + (rowH - 12) / 2,
                width:  colW - 8,
                height: 14
            )
            (cell as NSString).draw(in: cellRect, withAttributes: textAttrs)
        }
    }
}
