//
//  AnimatedGradientBorder.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import Combine

struct AnimatedGradientBorder: View {
    
    // MARK: - Configuration
    let colors: [Color]
    var cornerRadius: CGFloat = 24
    var lineWidth: CGFloat = 4.5
    var duration: Double = 3.0
    
    // MARK: - Body
    var body: some View {
        TimelineView(.animation) { timeline in
            let rotation = timeline.date
                .timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: duration) / duration * 360
            
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: colors),
                        center: .center,
                        angle: .degrees(rotation)
                    ),
                    lineWidth: lineWidth
                )
                .drawingGroup()
        }
    }
}

// MARK: - Preset Styles (Convenience)

extension AnimatedGradientBorder {
    
    static var merge: AnimatedGradientBorder {
        AnimatedGradientBorder(colors: [.orange, .purple, .pink])
    }
    
    static var split: AnimatedGradientBorder {
        AnimatedGradientBorder(colors: [.orange, .gray, .green, .yellow], cornerRadius: 25)
    }
    
    static var pdfTools: AnimatedGradientBorder {
        AnimatedGradientBorder(colors: [.purple, .gray, .pink, .green, .yellow], cornerRadius: 25)
    }
    
    static var `default`: AnimatedGradientBorder {
        AnimatedGradientBorder(colors: [.blue, .purple, .pink, .blue])
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 20) {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.gray.opacity(0.1))
            .frame(height: 80)
            .overlay(AnimatedGradientBorder.default)
            .padding(.horizontal)
        
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.gray.opacity(0.1))
            .frame(height: 80)
            .overlay(AnimatedGradientBorder.merge)
            .padding(.horizontal)
        
        RoundedRectangle(cornerRadius: 25)
            .fill(Color.gray.opacity(0.1))
            .frame(height: 80)
            .overlay(AnimatedGradientBorder.split)
            .padding(.horizontal)
        
        RoundedRectangle(cornerRadius: 25)
            .fill(Color.gray.opacity(0.1))
            .frame(height: 80)
            .overlay(AnimatedGradientBorder.pdfTools)
            .padding(.horizontal)
    }
    .padding()
}
