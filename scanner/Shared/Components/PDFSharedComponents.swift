//
//  PDFSharedComponents.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import PDFKit
import UniformTypeIdentifiers
import Combine

struct DocumentPickerView: UIViewControllerRepresentable {
    
    // MARK: - Properties
    let contentTypes: [UTType]
    let onPick: (URL) -> Void
    
    // MARK: - Coordinator
    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }
    
    // MARK: - UIViewControllerRepresentable
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController,
                                context: Context) {}
    
    // MARK: - Coordinator Class
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        
        private let onPick: (URL) -> Void
        
        init(onPick: @escaping (URL) -> Void) {
            self.onPick = onPick
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController,
                            didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            onPick(url)
        }
        
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            // No action needed — dismiss handled automatically
        }
    }
}

// MARK: - MultiDocumentPickerView (Multiple Files)

struct MultiDocumentPickerView: UIViewControllerRepresentable {
    
    // MARK: - Properties
    let contentTypes: [UTType]
    let onPick: ([URL]) -> Void
    
    // MARK: - Coordinator
    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }
    
    // MARK: - UIViewControllerRepresentable
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController,
                                context: Context) {}
    
    // MARK: - Coordinator Class
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        
        private let onPick: ([URL]) -> Void
        
        init(onPick: @escaping ([URL]) -> Void) {
            self.onPick = onPick
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController,
                            didPickDocumentsAt urls: [URL]) {
            let resolved: [URL] = urls.compactMap { url in
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                return url
            }
            onPick(resolved)
        }
        
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            // No action needed
        }
    }
}

// MARK: - PDFKitView

struct PDFKitView: UIViewRepresentable {
    
    // MARK: - Properties
    let document: PDFDocument
    
    // MARK: - UIViewRepresentable
    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales       = true
        pdfView.displayMode      = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.usePageViewController(true, withViewOptions: nil)
        pdfView.document         = document
        return pdfView
    }
    
    func updateUIView(_ uiView: PDFView, context: Context) {
        guard uiView.document !== document else { return }
        uiView.document = document
    }
}
