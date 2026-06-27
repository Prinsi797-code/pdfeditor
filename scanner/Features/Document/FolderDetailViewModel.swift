//
//  FolderDetailViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 16/04/26.
//

import SwiftUI
import Combine

// MARK: - Folder Detail ViewModel
final class FolderDetailViewModel: ObservableObject {

    // MARK: View Style
    enum ViewStyle { case list, grid }

    // MARK: Published State
    @Published var viewStyle:        ViewStyle          = .list
    @Published var isSelectMode:     Bool               = false
    @Published var selectedDocIDs:   Set<UUID>          = []
    @Published var showDeleteConfirm: Bool              = false
    @Published var showCamera:       Bool               = false
    @Published var showRenameDoc:    ScannedDocument?   = nil
    @Published var renameText:       String             = ""
    @Published var pendingUnlockDoc: ScannedDocument?   = nil
    @Published var showUnlockSheet:  Bool               = false
    @Published var unlockedDoc:      ScannedDocument?   = nil

    // MARK: - Doc Tap Handler
    func handleDocTap(_ doc: ScannedDocument) {
        if PasswordManager.isProtected(docID: doc.id.uuidString) {
            pendingUnlockDoc = doc
            showUnlockSheet  = true
        } else {
            unlockedDoc = doc
        }
    }

    func unlockSuccess() {
        unlockedDoc      = pendingUnlockDoc
        pendingUnlockDoc = nil
        showUnlockSheet  = false
    }

    func unlockFailed() {
        pendingUnlockDoc = nil
        showUnlockSheet  = false
    }

    // MARK: - Selection
    func toggleSelection(_ doc: ScannedDocument) {
        if selectedDocIDs.contains(doc.id) {
            selectedDocIDs.remove(doc.id)
        } else {
            selectedDocIDs.insert(doc.id)
        }
    }

    func enterSelectMode(for doc: ScannedDocument) {
        withAnimation(.easeInOut(duration: 0.2)) {
            isSelectMode = true
            selectedDocIDs.insert(doc.id)
        }
    }

    func cancelSelectMode() {
        withAnimation(.easeInOut(duration: 0.2)) {
            isSelectMode   = false
            selectedDocIDs = []
        }
    }

    func toggleSelectAll(in folder: DocFolder) {
        let allIDs = Set(folder.documents.map { $0.id })
        selectedDocIDs = selectedDocIDs.count == folder.documents.count ? [] : allIDs
    }

    // MARK: - Delete
    func deleteSelectedDocs(from folder: DocFolder, using vm: DocScannerViewModel) {
        folder.documents
            .filter { selectedDocIDs.contains($0.id) }
            .forEach { vm.deleteDocument($0, from: folder) }
        selectedDocIDs = []
        isSelectMode   = false
    }

    // MARK: - Rename
    func startRename(doc: ScannedDocument) {
        showRenameDoc = doc
        renameText    = doc.name
    }

    func confirmRename(in folder: DocFolder, using vm: DocScannerViewModel) {
        guard let doc = showRenameDoc else { return }
        let trimmed = renameText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        vm.renameDocument(doc, in: folder, newName: trimmed)
        showRenameDoc = nil
        renameText    = ""
    }

    // MARK: - View Style
    func toggleViewStyle() {
        viewStyle = viewStyle == .list ? .grid : .list
    }

    var viewStyleIcon: String {
        viewStyle == .list ? "square.grid.2x2" : "list.bullet"
    }

    // MARK: - Navigation Title
    func navigationTitle(for folder: DocFolder) -> String {
        isSelectMode ? "\(selectedDocIDs.count) Selected" : folder.name
    }
}
