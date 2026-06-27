//
//  DocumentModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//


import SwiftUI

// MARK: - Filter Type
enum FilterType: String, CaseIterable, Codable {
    case original   = "Original"
    case sharpBlack = "Sharp Black"
    case grayscale  = "Grayscale"
    case photo      = "Photo"
    case magic      = "Magic Color"

    var displayName: String { rawValue }
}

// MARK: - Scan Mode
enum ScanMode: String, CaseIterable {
    case document  = "Document"
    case photo     = "Photo"
    case signature = "Signature"
    case ocr       = "OCR"

    var icon: String {
        switch self {
        case .document:  return "doc.viewfinder"
        case .photo:     return "photo"
        case .signature: return "pencil.line"
        case .ocr:       return "text.viewfinder"
        }
    }
}

// MARK: - Scanned Document
struct ScannedDocument: Identifiable, Codable {

    var id: UUID = UUID()
    var name: String
    var createdAt: Date = Date()
    var pageCount: Int
    var filterType: FilterType = .original
    var imageDataArray: [Data] = []

    // MARK: Computed
    var formattedDate: String {
        DateFormatter.documentFormatter.string(from: createdAt)
    }

    var pages: [UIImage] {
        imageDataArray.compactMap { UIImage(data: $0) }
    }

    // MARK: Page Access
    func page(at index: Int) -> UIImage? {
        guard imageDataArray.indices.contains(index) else { return nil }
        return UIImage(data: imageDataArray[index])
    }

    func thumbnail(at index: Int, size: CGSize = CGSize(width: 120, height: 160)) -> UIImage? {
        page(at: index)?.resized(to: size)
    }
}

// MARK: - Doc Folder
struct DocFolder: Identifiable, Codable {

    var id: UUID = UUID()
    var name: String
    var createdAt: Date = Date()
    var documents: [ScannedDocument] = []
    var isFavorite: Bool = false

    // MARK: Computed
    var documentCount: Int { documents.count }

    var formattedDate: String {
        DateFormatter.documentFormatter.string(from: createdAt)
    }
}

// MARK: - DateFormatter Helper
private extension DateFormatter {
    static let documentFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd MMMM yyyy h:mm a"
        return f
    }()
}

// MARK: - UIImage Helpers
extension UIImage {

    func resized(to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func compressed(quality: CGFloat = 0.6) -> Data? {
        let maxWidth: CGFloat = 1200
        let scale = min(maxWidth / self.size.width, 1.0)
        let targetSize = CGSize(
            width:  self.size.width  * scale,
            height: self.size.height * scale
        )
        return resized(to: targetSize).jpegData(compressionQuality: quality)
    }
}
