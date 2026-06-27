//
//  ContentViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 16/04/26.
//

import SwiftUI
import Combine

// MARK: - Content ViewModel
final class ContentViewModel: ObservableObject {

    // MARK: Folder Actions
    @Published var showAddFolder:    Bool       = false
    @Published var newFolderName:    String     = ""
    @Published var folderToRename:   DocFolder? = nil
    @Published var renameText:       String     = ""

    // MARK: UI State
    @Published var showSearch:       Bool       = false
    @Published var searchQuery:      String     = ""
    @Published var showSideMenu:     Bool       = false

    // MARK: Folder Options Sheet
    @Published var folderForOptions: DocFolder? = nil
    @Published var showFolderOptions: Bool      = false

    // MARK: - Folder CRUD
    func createFolder(using vm: DocScannerViewModel) {
        let trimmed = newFolderName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        vm.addFolder(name: trimmed)
        newFolderName = ""
        showAddFolder = false
    }

    func confirmRename(using vm: DocScannerViewModel) {
        let trimmed = renameText.trimmingCharacters(in: .whitespaces)
        guard let folder = folderToRename, !trimmed.isEmpty else { return }
        vm.renameFolder(folder, newName: trimmed)
        folderToRename = nil
        renameText     = ""
    }

    func deleteFolder(_ folder: DocFolder, using vm: DocScannerViewModel) {
        vm.deleteFolder(folder)
    }

    // MARK: - Side Menu
    func openSideMenu() {
        withAnimation(.easeInOut(duration: 0.25)) {
            showSideMenu = true
        }
    }

    func closeSideMenu() {
        withAnimation(.easeInOut(duration: 0.25)) {
            showSideMenu = false
        }
    }


    func toggleSearch() {
        if showSideMenu { closeSideMenu() }
        withAnimation { showSearch.toggle() }
        if !showSearch { searchQuery = "" }
    }

    func cancelSearch() {
        withAnimation { showSearch = false }
        searchQuery = ""
    }

    // MARK: - Folder Options
    func showOptions(for folder: DocFolder) {
        folderForOptions  = folder
        showFolderOptions = true
    }

    func prepareRename(for folder: DocFolder) {
        folderToRename = folder
        renameText     = folder.name
    }
}
