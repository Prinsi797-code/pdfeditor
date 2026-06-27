//
//  BannerView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import Combine

struct BannerView: View {

    // MARK: - Properties
    @EnvironmentObject var settings: SettingsModel
    var onScanNow: () -> Void

    // MARK: - Body
    var body: some View {
        ZStack(alignment: .trailing) {
            // Background Image
            Image("banner")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: 180)
                .clipped()

            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color(.systemBackground).opacity(0.85),
                    Color.clear
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(maxWidth: .infinity)
            .frame(height: 180)

            // Content
            HStack {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Convert PDFs to images")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.primary)

                    Text("Quickly extract pages from a PDF as high-quality images.")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)

                    scanNowButton
                }
                .padding(.leading, 20)

                Spacer()
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
        .clipped()
    }

    // MARK: - Scan Now Button

    private var scanNowButton: some View {
        Button { onScanNow() } label: {
            HStack(spacing: 8) {
                Text("Scan Now")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)

                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.3))
                        .frame(width: 28, height: 28)
                    Image(systemName: "chevron.right.2")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .padding(.leading, 16)
            .padding(.trailing, 8)
            .padding(.vertical, 10)
            .background(Capsule().fill(settings.accentColor.color))
        }
    }
}
