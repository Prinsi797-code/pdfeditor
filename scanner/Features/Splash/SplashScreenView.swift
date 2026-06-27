//
//  SplashScreenView.swift
//  scanner
//
//  Created by Hevin Technoweb on 02/05/26.
//

import SwiftUI

struct SplashScreenView: View {

    @State private var scale:   CGFloat = 0.7
    @State private var opacity: Double  = 0.0

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(uiImage: UIImage(named: "logo") ?? UIImage())
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 8)

//                Text("Doc Flow")
//                    .font(.system(size: 26, weight: .bold, design: .rounded))
//                    .foregroundColor(.primary)
            }
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                    scale   = 1.0
                    opacity = 1.0
                }
            }
        }
    }
}
