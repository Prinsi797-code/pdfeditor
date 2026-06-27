//
//  PhotoOnlyView.swift
//  scanner
//
//  Created by Hevin Technoweb on 16/05/26.
//


import SwiftUI

struct PhotoOnlyView: View {
    @EnvironmentObject var vm:       DocScannerViewModel
    @EnvironmentObject var settings: SettingsModel
    @Environment(\.dismiss) private var dismiss

    @State private var pickedImages: [UIImage] = []
    @State private var showPicker  = true
    @State private var showReview  = false

    var body: some View {
        Color.black.ignoresSafeArea()
            .sheet(isPresented: $showPicker, onDismiss: {
                if pickedImages.isEmpty {
                    dismiss()
                } else {
                    showReview = true
                }
            }) {
                PHPickerRepresentable(selectedImages: $pickedImages)
            }
            .fullScreenCover(isPresented: $showReview) {
                ReviewScanView(
                    images: pickedImages,
                    filter: .original,
                    onSave: { folder, name in
                        vm.saveScannedDocument(
                            to:     folder,
                            images: pickedImages,
                            name:   name,
                            filter: .original,
                            docID:  UUID()
                        )
                        showReview = false
                        dismiss()
                    },
                    onRetake: {
                        showReview   = false
                        pickedImages = []
                        showPicker   = true
                    }
                )
                .environmentObject(vm)
            }
    }
}
