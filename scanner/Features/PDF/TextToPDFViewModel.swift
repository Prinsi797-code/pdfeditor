//
//  TextToPDFViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 20/04/26.
//

import SwiftUI
import Combine

// MARK: - Text To PDF ViewModel
final class TextToPDFViewModel: ObservableObject {

    // MARK: Published — Input
    @Published var inputText:    String  = ""
    @Published var fontSize:     CGFloat = 16
    @Published var fontName:     String  = "Helvetica"

    // MARK: Published — Output
    @Published var isConverting:   Bool  = false
    @Published var outputURL:      URL?  = nil
    @Published var showShareSheet: Bool  = false

    // MARK: Constants
    let availableFonts = ["Helvetica", "Georgia", "Courier", "TimesNewRomanPSMT", "Arial"]

    private enum Page {
        static let width:  CGFloat = 595.2
        static let height: CGFloat = 841.8
        static let margin: CGFloat = 40.0
        static var textRect: CGRect {
            CGRect(x: margin, y: margin, width: width - margin * 2, height: height - margin * 2)
        }
    }

    // MARK: - Convert
    func convertToPDF(completion: @escaping (Bool, String) -> Void) {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            completion(false, "Please enter some text first.")
            return
        }

        isConverting = true
        let text     = inputText
        let size     = fontSize
        let name     = fontName

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let font  = UIFont(name: name, size: size) ?? .systemFont(ofSize: size)
            let style = NSMutableParagraphStyle()
            style.lineBreakMode = .byWordWrapping

            let attrs: [NSAttributedString.Key: Any] = [
                .font:           font,
                .paragraphStyle: style
            ]
            let attrStr     = NSAttributedString(string: text, attributes: attrs)
            let framesetter = CTFramesetterCreateWithAttributedString(attrStr)

            let outURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("TextToPDF_\(Int(Date().timeIntervalSince1970)).pdf")

            let pageSize = CGSize(width: Page.width, height: Page.height)
            let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))

            do {
                try renderer.writePDF(to: outURL) { ctx in
                    var charIndex = 0
                    let total     = text.count

                    while charIndex < total {
                        ctx.beginPage()
                        let cgCtx = UIGraphicsGetCurrentContext()!
                        cgCtx.translateBy(x: 0, y: Page.height)
                        cgCtx.scaleBy(x: 1, y: -1)

                        let path  = CGMutablePath()
                        path.addRect(Page.textRect)
                        let frame = CTFramesetterCreateFrame(
                            framesetter,
                            CFRangeMake(charIndex, 0),
                            path,
                            nil
                        )
                        CTFrameDraw(frame, cgCtx)

                        let visible = CTFrameGetVisibleStringRange(frame)
                        guard visible.length > 0 else { break }
                        charIndex += visible.length
                    }
                }

                DispatchQueue.main.async {
                    self.outputURL      = outURL
                    self.isConverting   = false
                    self.showShareSheet = true
                    completion(true, "Text converted to PDF successfully!")
                }
            } catch {
                DispatchQueue.main.async {
                    self.isConverting = false
                    completion(false, "PDF creation failed: \(error.localizedDescription)")
                }
            }
        }
    }
}
