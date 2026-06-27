//
//  SecureDocumentSheet.swift
//  scanner
//
//  Created by Hevin Technoweb on 17/04/26.
//

import SwiftUI

struct SecureDocumentSheet: View {
    let docName:   String
    let onDone:    (String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var settings: SettingsModel

    @State private var wantsPassword  = false
    @State private var newPassword    = ""
    @State private var confirmPass    = ""
    @State private var errorMsg       = ""
    @State private var saving         = false

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
//                        Image(systemName: "doc.fill")
                        Image(systemName: "doc.fill")
                            .font(.system(size: DS.iconSize(.listRow)))
//                            .foregroundColor(settings.accentColor.color)
                        Text(docName)
//                            .font(.system(size: 15, weight: .medium))
                            .adaptiveFont(.body, weight: .medium)
                    }
                } header: {
                    Text("Document")
                }

                Section {
                    Toggle(isOn: $wantsPassword.animation()) {
                        Label("Password Protect", systemImage: "lock.fill")
                    }
                    .tint(settings.accentColor.color)
                } header: {
                    Text("Security")
                } footer: {
                    Text("Password Keychain mein securely store hota hai.")
//                        .font(.caption)
                        .adaptiveFont(.caption)
                }

                if wantsPassword {
                    Section {
                        SecureField("New Password", text: $newPassword)
                            .textContentType(.newPassword)
                        SecureField("Confirm Password", text: $confirmPass)
                            .textContentType(.newPassword)

                        if !errorMsg.isEmpty {
                            Text(errorMsg)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    } header: {
                        Text("Set Password")
                    } footer: {
                        Text("Minimum 4 characters hone chahiye.")
                            .font(.caption)
                    }
                }

                Section {
                    Button(action: handleSave) {
                        HStack {
                            Spacer()
                            if saving {
                                ProgressView()
                            } else {
                                Label("Save Document", systemImage: "square.and.arrow.down")
//                                    .font(.system(size: 16, weight: .semibold))
                                    .adaptiveFont(.headline, weight: .semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(saving)
                    .foregroundColor(.white)
                    .listRowBackground(settings.accentColor.color)
                }
            }
            .navigationTitle("Save Document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    // MARK: - Handle Save

    private func handleSave() {
        errorMsg = ""

        guard wantsPassword else {
            finalize(password: nil)
            return
        }

        guard newPassword.count >= 4 else {
            errorMsg = "Password kam se kam 4 characters ka hona chahiye."
            return
        }
        guard newPassword == confirmPass else {
            errorMsg = "Passwords match nahi kar rahe!"
            confirmPass = ""
            return
        }

        finalize(password: newPassword)
    }

    private func finalize(password: String?) {
        saving = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDone(password)
        }
    }
}
