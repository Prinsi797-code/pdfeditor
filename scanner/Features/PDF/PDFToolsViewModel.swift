//
//  PDFToolsViewModel.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import Combine

// MARK: - PDFToolsViewModel

final class PDFToolsViewModel: ObservableObject {
    
    @Published var selectedTool:   PDFToolType? = nil
    
    @Published var isLoading:      Bool         = false
    
    @Published var errorMessage:   String?      = nil
    
    @Published var successMessage: String?      = nil
    
    @Published var showAlert:      Bool         = false
    
    // MARK: - Private
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Init
    init() {
        setupAlertAutoDismiss()
    }
    
    // MARK: - Tool Selection
    
    func selectTool(_ tool: PDFToolType) {
        selectedTool = tool
    }
    
    func clearSelection() {
        selectedTool = nil
    }
    
    // MARK: - Alert Handling
    
    func showError(_ message: String) {
        errorMessage   = message
        successMessage = nil
        showAlert      = true
    }
    
    func showSuccess(_ message: String) {
        successMessage = message
        errorMessage   = nil
        showAlert      = true
    }
    
    func dismissAlert() {
        showAlert      = false
        errorMessage   = nil
        successMessage = nil
    }
    
    // MARK: - Loading State
    
    func setLoading(_ loading: Bool) {
        isLoading = loading
    }
    
    // MARK: - Computed Properties
    
    var alertTitle: String {
        errorMessage != nil ? "Error" : "Success"
    }
    
    var alertMessage: String {
        errorMessage ?? successMessage ?? ""
    }
    
    var hasError: Bool {
        errorMessage != nil
    }
    
    // MARK: - Private Helpers
    
    private func setupAlertAutoDismiss() {
        $showAlert
            .filter { $0 }
            .delay(for: .seconds(3), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.showAlert = false
            }
            .store(in: &cancellables)
    }
}
