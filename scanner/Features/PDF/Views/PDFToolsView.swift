//
//  PDFToolsView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//

import SwiftUI
import Combine

// MARK: - PDFToolsView

struct PDFToolsView: View {

    // MARK: - ViewModel
    @StateObject private var viewModel = PDFToolsViewModel()
    
    @State private var isAdVisible = false

    // MARK: - Local State
    @State private var navigateTo: PDFToolType? = nil
    @ObservedObject private var config = AdConfigManager.shared
    @EnvironmentObject var vm:       DocScannerViewModel
    @EnvironmentObject var settings: SettingsModel

   
    // MARK: - Grid
    private var columns: [GridItem] {
        let isIPad = UIDevice.current.userInterfaceIdiom == .pad
        let count = isIPad ? 4 : 3
        return Array(
            repeating: GridItem(.flexible(), spacing: isIPad ? 20 : 16),
            count: count
        )
    }


    // MARK: - Body
    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            VStack(spacing: 0) {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 24) {
                        ForEach(PDFToolType.allCases) { tool in
                            Button {
                                AnalyticsManager.shared.logEvent("pdf_tool_tapped", params: [
                                    "tool_name": tool.rawValue
                                ])
                                navigateTo = tool
                            } label: {
                                PDFToolCell(tool: tool)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 24)
                    .padding(.bottom, 20)
                }
                PDFToolsNativeAdView()
            }

            // MARK: Lottie Decoration
//            VStack {
//                Spacer()
//                LottieView(filename: "Blooming1")
//                    .frame(height: 180)
//                    .rotationEffect(.degrees(-40))
//                    .offset(x: 160, y: -110)
//                    .allowsHitTesting(false)
//            }
            .ignoresSafeArea(edges: .bottom)
        }
        .navigationTitle("PDF Tools")
        .navigationBarTitleDisplayMode(.inline)
        .tint(.blue)
        .onAppear {
            AnalyticsManager.shared.logScreen("pdf_tools_screen")
        }
        .background(
            NavigationLink(
                destination: destinationView(for: navigateTo),
                tag: navigateTo ?? .openPDF,
                selection: $navigateTo
            ) { EmptyView() }
        )
    }

    // MARK: - Navigation Destination

    @ViewBuilder
    private func destinationView(for tool: PDFToolType?) -> some View {
        switch tool {
        case .openPDF:    OpenPDFView() .environmentObject(vm)
                .environmentObject(settings)

        case .mergePDF:   MergePDFView()
        case .splitPDF:   SplitPDFView()
        case .pdfToImage: PDFToImageView()
        case .textToPDF:  TextToPDFView()
        case .pdfToText:  PDFToTextView()
        case .pdfToZIP:   PDFToZIPView()
        case .pageAdjust: PageAdjustView()
        case .compress:   CompressPDFView()
        case .jpgToPng:   ImageConverterView(conversionType: .jpgToPng)
        case .pngToJpg:   ImageConverterView(conversionType: .pngToJpg)
        case .jpegToPng:  ImageConverterView(conversionType: .jpegToPng)
        case .imageToPDF: ImageToPDFView()
        case .excelToPDF:  ExcelToPDFView()
        case .pdfToWord:   PDFToWordView()
        case .wordToPDF:   WordToPDFView()
        case .pdfToExcel:  PDFToExcelView()
        case .none:       EmptyView()
        }
    }
}

// MARK: - PDFToolCell

struct PDFToolCell: View {
    let tool: PDFToolType

    private var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    private var circleSize: CGFloat { isIPad ? 110 : 80 }
    private var iconSize:   CGFloat { isIPad ? 44  : 30 }
    private var textSize:   CGFloat { isIPad ? 14  : 11 }
    private var spacing:    CGFloat { isIPad ? 14  : 10 }

    var body: some View {
        VStack(spacing: spacing) {
            ZStack {
                Circle()
                    .fill(Color(.systemBackground))
                    .frame(width: circleSize, height: circleSize)
                    .shadow(color: .primary.opacity(0.08), radius: 6, x: 0, y: 3)

                Image(systemName: tool.icon)
                    .font(.system(size: iconSize, weight: .medium))
                    .foregroundColor(tool.iconColor)
            }

            Text(tool.rawValue)
                .font(.system(size: textSize, weight: .regular))
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, isIPad ? 12 : 8)
    }
}

// MARK: - PlaceholderToolView

struct PlaceholderToolView: View {

    let title: String
    let icon: String

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text(title)
                .font(.title2)
                .fontWeight(.semibold)

            Text("Coming Soon")
                .font(.subheadline)
                .foregroundColor(.gray)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(Color(.systemGray5))
                .cornerRadius(20)
        }
        .navigationTitle(title)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
