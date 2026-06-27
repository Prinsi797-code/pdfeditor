//
//  PDFToolItem.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//


import SwiftUI

// MARK: - PDF Tool Type
enum PDFToolType: String, CaseIterable, Identifiable {

    case openPDF    = "Open PDF"
    case mergePDF   = "Add/Merge Files"
    case splitPDF   = "Split PDF"
    case pdfToImage = "PDF To Image"
    case imageToPDF = "Image to PDF"
    case pdfToZIP   = "PDF To ZIP"
    case pageAdjust = "PDF page adjustment"
    case compress   = "Compress"
    case excelToPDF   = "Excel to PDF"
    case pdfToWord    = "PDF to Word"
    case wordToPDF    = "Word to PDF"
    case pdfToExcel   = "PDF to Excel"
    case textToPDF  = "Text To PDF"
    case pdfToText  = "PDF To Text"
    case jpgToPng   = "JPG to PNG"
    case pngToJpg   = "PNG to JPG"
    case jpegToPng  = "JPEG to PNG"

    var id: String { rawValue }

    // MARK: Icon
    var icon: String {
        switch self {
        case .openPDF:    return "doc.fill"
        case .mergePDF:   return "arrow.triangle.merge"
        case .splitPDF:   return "scissors"
        case .pdfToImage: return "doc.richtext"
        case .textToPDF:  return "text.badge.plus"
        case .pdfToText:  return "doc.text"
        case .pdfToZIP:   return "archivebox"
        case .pageAdjust: return "slider.horizontal.3"
        case .compress:   return "arrow.down.right.and.arrow.up.left"
        case .jpgToPng:   return "arrow.2.squarepath"
        case .pngToJpg:   return "arrow.2.squarepath"
        case .jpegToPng:  return "arrow.2.squarepath"
        case .imageToPDF:  return "photo.on.rectangle.angled"
        case .excelToPDF:  return "tablecells.fill"
        case .pdfToWord:   return "doc.text.fill"
        case .wordToPDF:   return "doc.fill"
        case .pdfToExcel:  return "chart.bar.doc.horizontal.fill"

        }
    }

    // MARK: Icon Color
    var iconColor: Color {
        switch self {
        case .openPDF:    return Color(hex: "#FF5733")
        case .mergePDF:   return Color(hex: "#E74C3C")
        case .splitPDF:   return Color(hex: "#27AE60")
        case .pdfToImage: return Color(hex: "#F39C12")
        case .textToPDF:  return Color(hex: "#27AE60")
        case .pdfToText:  return Color(hex: "#8E44AD")
        case .pdfToZIP:   return Color(hex: "#1ABC9C")
        case .pageAdjust: return Color(hex: "#9B59B6")
        case .compress:   return Color(hex: "#3498DB")
        case .jpgToPng:   return Color(hex: "#E67E22")
        case .pngToJpg:   return Color(hex: "#2980B9")
        case .jpegToPng:  return Color(hex: "#16A085")
        case .imageToPDF: return Color(hex: "#2980B9")
        case .excelToPDF:  return .green
        case .pdfToWord:   return .blue
        case .wordToPDF:   return Color(.systemIndigo)
        case .pdfToExcel:  return .green

        }
    }
}

// MARK: - Color Hex Init
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let a, r, g, b: UInt64
        switch hex.count {
        case 3:  (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:  (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:  (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red:     Double(r) / 255,
            green:   Double(g) / 255,
            blue:    Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
