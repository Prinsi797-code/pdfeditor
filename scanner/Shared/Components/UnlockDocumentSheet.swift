//
//  UnlockDocumentSheet.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//


import SwiftUI

// MARK: - Unlock Document Sheet
struct UnlockDocumentSheet: View {

    // MARK: Input
    let docName:   String
    let docID:     String
    let onSuccess: () -> Void
    let onCancel:  () -> Void

    // MARK: Environment
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var settings: SettingsModel

    // MARK: State
    @State private var password: String = ""
    @State private var errorMsg: String = ""
    @State private var shakeIt:  Bool   = false
    @State private var attempts: Int    = 0

    // MARK: Body
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                lockIcon
                docTitle
                passwordField
                unlockButton
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                        onCancel()
                    }
                }
            }
        }
    }

    // MARK: - Subviews

    private var lockIcon: some View {
        ZStack {
            Circle()
                .fill(settings.accentColor.color.opacity(0.12))
                .frame(width: 90, height: 90)
            Image(systemName: "lock.fill")
                .font(.system(size: 38))
                .foregroundColor(settings.accentColor.color)
        }
        .padding(.top, 30)
    }

    private var docTitle: some View {
        VStack(spacing: 6) {
            Text("Protected Document")
                .font(.system(size: 20, weight: .bold))
            Text(docName)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
    }

    private var passwordField: some View {
        VStack(alignment: .leading, spacing: 8) {
            SecureField("Enter Password", text: $password)
                .textContentType(.password)
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(errorMsg.isEmpty ? Color.clear : Color.red, lineWidth: 1.5)
                )
                .modifier(ShakeEffect(trigger: shakeIt))
                .padding(.horizontal)

            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, 20)
            }
        }
    }

    private var unlockButton: some View {
        Button(action: handleUnlock) {
            Text("Unlock")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [settings.accentColor.color,
                                 settings.accentColor.color.opacity(0.75)],
                        startPoint: .topLeading,
                        endPoint:   .bottomTrailing
                    )
                )
                .cornerRadius(14)
                .padding(.horizontal)
        }
        .disabled(password.isEmpty)
    }

    // MARK: - Logic
    private func handleUnlock() {
        guard PasswordManager.verify(password, docID: docID) else {
            attempts += 1
            errorMsg  = attempts >= 3
                ? "Wrong password. \(attempts) failed attempts."
                : "Incorrect password. Please try again."
            password  = ""
            withAnimation(.default) { shakeIt.toggle() }
            return
        }
        dismiss()
        onSuccess()
    }
}

// MARK: - Shake Effect
struct ShakeEffect: GeometryEffect {

    var trigger: Bool
    var amount: CGFloat = 8
    var shakesPerUnit   = 3

    var animatableData: CGFloat {
        get { trigger ? 1 : 0 }
        set { }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = amount * sin(animatableData * .pi * CGFloat(shakesPerUnit))
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}
