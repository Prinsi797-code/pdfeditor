//
//  PHPickerRepresentable.swift
//  scanner
//

import SwiftUI
import PhotosUI

struct PHPickerRepresentable: UIViewControllerRepresentable {

    @Binding var selectedImages: [UIImage]
    var selectionLimit: Int = 0         
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.selectionLimit = selectionLimit   // 0 = no limit
        config.filter         = .images
        config.preferredAssetRepresentationMode = .current
        let picker            = PHPickerViewController(configuration: config)
        picker.delegate       = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}
}

extension PHPickerRepresentable {

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {

        private let parent: PHPickerRepresentable

        init(_ parent: PHPickerRepresentable) { self.parent = parent }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else { return }

            let group   = DispatchGroup()
            var loaded  = [(index: Int, image: UIImage)]()
            let lock    = NSLock()

            for (i, result) in results.enumerated() {
                group.enter()

                if result.itemProvider.hasItemConformingToTypeIdentifier("public.image") {
                    result.itemProvider.loadDataRepresentation(
                        forTypeIdentifier: "public.image"
                    ) { data, _ in
                        defer { group.leave() }
                        guard let data else { return }

                        if let image = UIImage.downsampledFromData(data, maxDimension: 2048) {
                            lock.lock()
                            loaded.append((i, image))
                            lock.unlock()
                        }
                    }
                } else {
                    result.itemProvider.loadObject(ofClass: UIImage.self) { object, _ in
                        defer { group.leave() }
                        if let image = object as? UIImage {
                            let resized = image.downsampledForEditing()
                            lock.lock()
                            loaded.append((i, resized))
                            lock.unlock()
                        }
                    }
                }
            }

            group.notify(queue: .main) { [weak self] in
                let sorted = loaded.sorted { $0.index < $1.index }.map { $0.image }
                self?.parent.selectedImages.append(contentsOf: sorted)
            }
        }
    }
}
