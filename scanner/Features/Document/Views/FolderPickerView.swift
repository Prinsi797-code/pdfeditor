//
//  FolderPickerView.swift
//  scanner
//
//  Created by Hevin Technoweb on 14/04/26.
//
import SwiftUI

struct FolderPickerView: View {
    let folders:    [DocFolder]
    @Binding var selectedFolder: DocFolder?
    @Binding var docName: String
    @Environment(\.dismiss) var dismiss
    let onConfirm: (DocFolder) -> Void

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Document Name")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                    TextField("Enter name", text: $docName)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 15))
                }
                .padding(16)
                .background(Color(.secondarySystemBackground))

                Divider()

                if folders.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "folder.badge.questionmark")
                            .font(.system(size: 40))
                            .foregroundColor(.gray)
                        Text("No folders yet.\nGo back and create a folder first.")
                            .multilineTextAlignment(.center)
                            .foregroundColor(.gray)
                            .font(.system(size: 14))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(folders, id: \.id) { folder in
                        Button {
                            selectedFolder = folder
                            onConfirm(folder)
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: selectedFolder?.id == folder.id
                                      ? "checkmark.circle.fill" : "folder.fill")
                                    .foregroundColor(selectedFolder?.id == folder.id
                                                     ? .blue : .orange)
                                    .font(.system(size: 22))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(folder.name)
                                        .foregroundColor(.primary)
                                        .font(.system(size: 15, weight: .medium))
                                    Text("\(folder.documentCount) documents")
                                        .foregroundColor(.gray)
                                        .font(.system(size: 12))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.gray)
                                    .font(.system(size: 13))
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Save To Folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
