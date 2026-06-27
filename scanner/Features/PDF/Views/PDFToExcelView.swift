//
//  PDFToExcelView.swift
//  scanner
//
//  Created by Hevin Technoweb on 19/05/26.
//

import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct PDFToExcelView: View {

    @State private var selectedURL:  URL?    = nil
    @State private var exportedURL:  URL?    = nil
    @State private var isProcessing: Bool    = false
    @State private var showPicker:   Bool    = false
    @State private var showShare:    Bool    = false
    @State private var errorMsg:     String? = nil
    @State private var progress:     String  = ""
    @Environment(\.dismiss) private var dismiss
    @StateObject private var interLoader = InterstitialAdLoader()
    @State private var didAppear = false


    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.12))
                    .frame(width: 100, height: 100)
                Image(systemName: "chart.bar.doc.horizontal.fill")
                    .font(.system(size: 44))
                    .foregroundColor(.green)
            }

            Text("PDF to Excel")
                .font(.title2).fontWeight(.semibold)

            Text("Extract tables and text from PDF and export as .xlsx spreadsheet.")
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
                Text(progress).font(.system(size: 13)).foregroundColor(.secondary)
            }

            if let err = errorMsg {
                Text(err).font(.system(size: 13)).foregroundColor(.red)
                    .multilineTextAlignment(.center).padding(.horizontal, 32)
            }

            VStack(spacing: 12) {
                Button { showPicker = true
                    AnalyticsManager.shared.logEvent("pdf_add_tapped", params: [
                        "screen": "pdf_to_excel", "source": "select_file"
                    ])
                } label: {
                    Label("Select PDF", systemImage: "folder.fill")
                        .fontWeight(.semibold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.green).cornerRadius(14)
                }

                if selectedURL != nil {
                    Button { convertPDFToExcel() } label: {
                        Group {
                            if isProcessing {
                                ProgressView().tint(.white)
                            } else {
                                Label("Convert to Excel", systemImage: "arrow.right.circle.fill")
                                    .fontWeight(.semibold).foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.green.opacity(0.8)).cornerRadius(14)
                    }
                    .disabled(isProcessing)
                }

                if exportedURL != nil {
                    Button { showShare = true } label: {
                        Label("Share .xlsx", systemImage: "square.and.arrow.up")
                            .fontWeight(.semibold).foregroundColor(.green)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(Color.green.opacity(0.1)).cornerRadius(14)
                    }
                }
            }
            .padding(.horizontal, 32)

            Spacer()
        }
        .navigationTitle("PDF to Excel")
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
            AnalyticsManager.shared.logScreen("pdf_to_excel_screen")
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

    private func convertPDFToExcel() {
        guard let url = selectedURL else { return }
        AnalyticsManager.shared.logEvent("pdf_to_excel_started", params: [
            "file_name": url.lastPathComponent
        ])
        
        isProcessing = true; errorMsg = nil; progress = "Reading PDF..."

        DispatchQueue.global(qos: .userInitiated).async {
            let result = PDFExcelConverter.convert(url: url) { msg in
                DispatchQueue.main.async { progress = msg }
            }
            DispatchQueue.main.async {
                isProcessing = false; progress = ""
                switch result {
                case .success(let u): exportedURL = u
                    AnalyticsManager.shared.logEvent("pdf_to_excel_completed", params: ["success": true])
                case .failure(let e): errorMsg    = e.localizedDescription
                    AnalyticsManager.shared.logEvent("pdf_to_excel_completed", params: [
                        "success": false, "error": e.localizedDescription
                    ])
                }
            }
        }
    }
}

// MARK: - PDF → Excel Converter
struct PDFExcelConverter {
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

        onProgress("Extracting content...")

        // Saare pages se rows extract karo
        var allRows: [[String]] = [["Page", "Line", "Content"]]

        for i in 0..<pdf.pageCount {
            onProgress("Processing page \(i + 1) of \(pdf.pageCount)...")
            guard let page = pdf.page(at: i),
                  let text = page.string else { continue }

            let lines = text.components(separatedBy: "\n")
                            .map { $0.trimmingCharacters(in: .whitespaces) }
                            .filter { !$0.isEmpty }

            for (lineIdx, line) in lines.enumerated() {
                if line.contains("\t") {
                    let cells = line.components(separatedBy: "\t")
                    allRows.append(cells)
                } else {
                    allRows.append(["\(i + 1)", "\(lineIdx + 1)", line])
                }
            }
        }

        onProgress("Building .xlsx file...")

        let xlsx = buildXLSX(rows: allRows,
                             sheetName: url.deletingPathExtension().lastPathComponent)

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(url.deletingPathExtension().lastPathComponent).xlsx")

        do {
            try xlsx.write(to: outURL)
            return .success(outURL)
        } catch {
            return .failure(error)
        }
    }

    // MARK: - Build minimal valid .xlsx
    private static func buildXLSX(rows: [[String]], sheetName: String) -> Data {
        let maxCols = rows.map { $0.count }.max() ?? 1

        var sheetData = "<sheetData>"
        for (rowIdx, row) in rows.enumerated() {
            sheetData += "<row r=\"\(rowIdx + 1)\">"
            for (colIdx, cell) in row.enumerated() {
                let colLetter = columnLetter(colIdx)
                let cellRef   = "\(colLetter)\(rowIdx + 1)"
                let escaped   = cell
                    .replacingOccurrences(of: "&", with: "&amp;")
                    .replacingOccurrences(of: "<", with: "&lt;")
                    .replacingOccurrences(of: ">", with: "&gt;")
                    .replacingOccurrences(of: "\"", with: "&quot;")

                if rowIdx == 0 {
                    sheetData += "<c r=\"\(cellRef)\" t=\"inlineStr\" s=\"1\"><is><t>\(escaped)</t></is></c>"
                } else {
                    sheetData += "<c r=\"\(cellRef)\" t=\"inlineStr\"><is><t>\(escaped)</t></is></c>"
                }
            }
            sheetData += "</row>"
        }
        sheetData += "</sheetData>"

        // Column widths
        var colsXML = "<cols>"
        for i in 0..<maxCols {
            colsXML += "<col min=\"\(i+1)\" max=\"\(i+1)\" width=\"20\" customWidth=\"1\"/>"
        }
        colsXML += "</cols>"

        let sheetXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
          \(colsXML)
          \(sheetData)
        </worksheet>
        """

        let stylesXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
          <fonts><font><sz val="11"/></font><font><sz val="11"/><b/><color rgb="FF4472C4"/></font></fonts>
          <fills><fill><patternFill patternType="none"/></fill>
                 <fill><patternFill patternType="gray125"/></fill>
                 <fill><patternFill patternType="solid"><fgColor rgb="FFD9E1F2"/></patternFill></fill></fills>
          <borders><border><left/><right/><top/><bottom/><diagonal/></border></borders>
          <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
          <cellXfs>
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
            <xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/>
          </cellXfs>
        </styleSheet>
        """

        let workbookXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
                  xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
          <sheets>
            <sheet name="Sheet1" sheetId="1" r:id="rId1"/>
          </sheets>
        </workbook>
        """

        let contentTypes = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml"  ContentType="application/xml"/>
          <Override PartName="/xl/workbook.xml"
            ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
          <Override PartName="/xl/worksheets/sheet1.xml"
            ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
          <Override PartName="/xl/styles.xml"
            ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
        </Types>
        """

        let relsXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          <Relationship Id="rId1"
            Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument"
            Target="xl/workbook.xml"/>
        </Relationships>
        """

        let xlRelsXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          <Relationship Id="rId1"
            Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet"
            Target="worksheets/sheet1.xml"/>
          <Relationship Id="rId2"
            Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles"
            Target="styles.xml"/>
        </Relationships>
        """

        return PDFWordConverter.createZIPPublic(files: [
            "[Content_Types].xml":              contentTypes,
            "_rels/.rels":                       relsXML,
            "xl/workbook.xml":                   workbookXML,
            "xl/_rels/workbook.xml.rels":        xlRelsXML,
            "xl/worksheets/sheet1.xml":          sheetXML,
            "xl/styles.xml":                     stylesXML
        ])
    }

    private static func columnLetter(_ index: Int) -> String {
        var result = ""
        var i = index
        repeat {
            result = String(UnicodeScalar(65 + (i % 26))!) + result
            i = i / 26 - 1
        } while i >= 0
        return result
    }
}
