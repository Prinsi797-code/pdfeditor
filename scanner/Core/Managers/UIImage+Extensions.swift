//
//  UIImage+Extensions.swift
//  scanner
//
//  Created by Hevin Technoweb on 04/05/26.
//
import UIKit

extension UIImage {
    func normalisedOrientation() -> UIImage {
        guard imageOrientation != .up else { return self }
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
