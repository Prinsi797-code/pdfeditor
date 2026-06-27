//
//  LottieView.swift
//  scanner
//
//  Created by Hevin Technoweb on 14/04/26.
//
import SwiftUI
import DotLottie

struct LottieView: View {
    var filename: String

    var body: some View {
        DotLottieAnimation(
            fileName: filename,
            config: AnimationConfig(
                autoplay: true,
                loop: true
            )
        )
        .view()
    }
}
