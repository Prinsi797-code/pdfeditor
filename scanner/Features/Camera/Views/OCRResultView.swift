//
//  OCRResultView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//


import SwiftUI
import Combine

struct OCRResultView: View {

    // MARK: - Properties
    let text: String
    let isLoading: Bool

    @Environment(\.dismiss) private var dismiss

    // MARK: - Body
    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    loadingState
                } else if text.isEmpty {
                    emptyState
                } else {
                    textContent
                }
            }
            .navigationTitle("Extracted Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        UIPasteboard.general.string = text
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .disabled(text.isEmpty)
                }
            }
        }
    }

    // MARK: - Loading State

    private var loadingState: some View {
        ProgressView("Extracting text...")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "text.viewfinder")
                .font(.system(size: 40))
                .foregroundColor(.gray)
            Text("No text found in document")
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Text Content

    private var textContent: some View {
        ScrollView {
            Text(text)
                .font(.system(size: 15))
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
