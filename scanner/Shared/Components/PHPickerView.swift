//  PHPickerView.swift
//  scanner

import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct PHPickerView: UIViewControllerRepresentable {

    var allowedTypes: [UTType]
    var completion: (UIImage?, URL?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(completion: completion) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.selectionLimit = 1

        config.filter = .images

        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    // MARK: - Coordinator
    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let completion: (UIImage?, URL?) -> Void
        init(completion: @escaping (UIImage?, URL?) -> Void) { self.completion = completion }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider else {
                completion(nil, nil); return
            }

            if provider.canLoadObject(ofClass: UIImage.self) {
                provider.loadObject(ofClass: UIImage.self) { object, _ in
                    let image = object as? UIImage
                    provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
                        let tempURL: URL? = {
                            guard let url else { return nil }
                            let dest = FileManager.default.temporaryDirectory
                                .appendingPathComponent(url.lastPathComponent)
                            try? FileManager.default.copyItem(at: url, to: dest)
                            return dest
                        }()
                        DispatchQueue.main.async {
                            self.completion(image, tempURL)
                        }
                    }
                }
            }
        }
    }
}
