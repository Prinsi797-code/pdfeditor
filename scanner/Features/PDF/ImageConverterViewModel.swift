//
//  ImageConverterViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 29/04/26.
//

import SwiftUI
import UniformTypeIdentifiers
import Combine

// MARK: - Image Conversion Type
enum ImageConversionType {
    case jpgToPng
    case pngToJpg
    case jpegToPng

    var title: String {
        switch self {
        case .jpgToPng:  return "JPG to PNG"
        case .pngToJpg:  return "PNG to JPG"
        case .jpegToPng: return "JPEG to PNG"
        }
    }

    var outputExtension: String {
        switch self {
        case .jpgToPng, .jpegToPng: return "png"
        case .pngToJpg:             return "jpg"
        }
    }

    var accentHex: String {
        switch self {
        case .jpgToPng:  return "#E67E22"
        case .pngToJpg:  return "#2980B9"
        case .jpegToPng: return "#16A085"
        }
    }

    var allowedUTTypes: [UTType] {
        switch self {
        case .jpgToPng, .jpegToPng: return [.jpeg]
        case .pngToJpg:             return [.png]
        }
    }
}

// MARK: - Image Converter ViewModel
final class ImageConverterViewModel: ObservableObject {

    // MARK: Published
    @Published var selectedImageURL:  URL?     = nil
    @Published var selectedImage:     UIImage? = nil
    @Published var convertedImage:    UIImage? = nil
    @Published var isPickerPresented: Bool     = false
    @Published var isConverting:      Bool     = false
    @Published var showShareSheet:    Bool     = false
    @Published var outputURL:         URL?     = nil

    // MARK: Properties
    let conversionType: ImageConversionType

    init(type: ImageConversionType) {
        self.conversionType = type
    }

    // MARK: - Load Image
    func loadImage(url: URL) {
        selectedImageURL = url
        let accessing    = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        guard
            let data  = try? Data(contentsOf: url),
            let image = UIImage(data: data)
        else { return }

        selectedImage  = image
        convertedImage = nil
        outputURL      = nil
    }

    // MARK: - Convert
    func convert(completion: @escaping (Bool, String) -> Void) {
        guard let source = selectedImage else {
            completion(false, "Please select an image first.")
            return
        }

        isConverting = true
        let type     = conversionType
        let baseName = (selectedImageURL?.deletingPathExtension().lastPathComponent ?? "converted") + "_converted"

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let (imageData, fileName): (Data?, String) = {
                switch type {
                case .jpgToPng, .jpegToPng:
                    return (source.pngData(), "\(baseName).png")
                case .pngToJpg:
                    return (source.jpegData(compressionQuality: 0.9), "\(baseName).jpg")
                }
            }()

            guard let data = imageData else {
                DispatchQueue.main.async {
                    self.isConverting = false
                    completion(false, "Conversion failed. Please try another image.")
                }
                return
            }

            let outURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

            do {
                try data.write(to: outURL)
                let result = UIImage(data: data)
                DispatchQueue.main.async {
                    self.convertedImage = result
                    self.outputURL      = outURL
                    self.isConverting   = false
                    self.showShareSheet = true
                    completion(true, "Image converted successfully!")
                }
            } catch {
                DispatchQueue.main.async {
                    self.isConverting = false
                    completion(false, "Failed to save: \(error.localizedDescription)")
                }
            }
        }
    }

    // MARK: - Reset
    func reset() {
        selectedImageURL = nil
        selectedImage    = nil
        convertedImage   = nil
        outputURL        = nil
        showShareSheet   = false
    }
}
