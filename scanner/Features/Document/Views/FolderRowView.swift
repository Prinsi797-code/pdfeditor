import SwiftUI

// MARK: - Folder Row (exactly like Doc Scanner app)
struct FolderRowView: View {
    let folder: DocFolder
    

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.systemGray5))
                    .frame(width: 52, height: 44)
                
                Image(systemName: "folder.fill")
                    .font(.system(size: 30))
                    .foregroundColor(Color(.systemGray2))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(folder.name)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.primary)

                HStack(spacing: 6) {
                    Text(folder.formattedDate)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)

                    // Doc count badge
                    Text("\(folder.documentCount)")
                        .font(.system(size: 11))
                        .foregroundColor(.gray)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.gray.opacity(0.4), lineWidth: 1)
                        )
                }
            }

            Spacer()
        }
        .padding(.vertical, 15)
    }
}

// MARK: - Side Menu
struct SideMenuView: View {
    @Binding var isShowing: Bool
    @Binding var showPDFTools: Bool
    @Binding var showFavorites: Bool
    @EnvironmentObject var settings: SettingsModel
    @Binding var showSettings: Bool
    @Environment(\.colorScheme) var colorScheme
    @State private var showShareApp  = false

    private let menuItems: [(String, String)] = [
        ("PDF Editor", "doc.viewfinder"),
        ("Favourites",     "heart.fill"),
        ("PDF Tools", "doc.on.doc.fill"),
        ("Settings", "gearshape"),
//        ("Share App", "square.and.arrow.up"),
//        ("Rate Us", "star"),
        ("Privacy Policy", "lock.shield"),
        ("Contact Us", "envelope")
    ]
    
    var wavyColor: Color {
        colorScheme == .dark
            ? Color(red: 0.12, green: 0.04, blue: 0.04)  // #1F0B0A
            : Color(red: 1.0,  green: 0.93, blue: 0.92)   // light: soft pink
    }

    var wavyDotColor: Color {
        colorScheme == .dark
            ? Color(red: 0.12, green: 0.04, blue: 0.04)
            : Color(red: 1.0,  green: 0.93, blue: 0.92)
    }


    var body: some View {
        ZStack(alignment: .leading) {
            Color.white.opacity(0.001)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
                }
                
            VStack(alignment: .leading, spacing: 0) {

                // Header
                ZStack(alignment: .bottomLeading) {
                                GeometryReader { geo in
                                    WavyHeaderShape()
                                        .fill(wavyColor)
                                        .frame(height: 140)
                                    
                                    Circle()
                                        .fill(wavyDotColor)
                                        .frame(width: 14, height: 14)
                                        .offset(x: 60, y: 95)
                                }
                                .frame(height: 140)

                    HStack(spacing: 10) {
                        Image("logo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 42, height: 42)

                        Text("PDF Editor")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                    .padding(.leading, 20)
                    .padding(.bottom, 20)
                }
                .frame(height: 140)

                Divider()

                ForEach(menuItems, id: \.0) { item in
                    Button(action: { handleMenuTap(item.0) }) {
                        menuRow(item: item)
                    }
                    if item.0 == "PDF Tools" {
                        Divider().padding(.leading, 60)
                    }
                }

                Spacer()

                // ── Bottom-left wavy blob ──
                GeometryReader { geo in
                    WavyBottomBlob()
                        .fill(wavyColor)
                        .frame(width: 160, height: 160)
                        .offset(x: -40, y: 40)
                }
                .frame(height: 120)
            }
            .frame(width: UIScreen.main.bounds.width * 0.72)
            .background(Color(.systemBackground))
            .ignoresSafeArea(edges: .top)
        }
//        .sheet(isPresented: $showSettings) {
//            SettingsView()
//                .environmentObject(settings)
//                .preferredColorScheme(settings.theme.colorScheme)
//        }
        .sheet(isPresented: $showShareApp) {
            ActivityShareSheet(activityItems: [
                "Check out PDF Editor app!",
                URL(string: "https://apps.apple.com/app/idYOUR_APP_ID")!
            ])
        }
    }
    // Header shape
    struct WavyHeaderShape: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: rect.maxX, y: 0))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.height * 0.55))
            path.addCurve(
                to: CGPoint(x: 0, y: rect.height * 0.80),
                control1: CGPoint(x: rect.maxX * 0.65, y: rect.height * 1.05),
                control2: CGPoint(x: rect.maxX * 0.30, y: rect.height * 0.50)
            )
            path.closeSubpath()
            return path
        }
    }

    // bottom left shape
    struct WavyBottomBlob: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            
            let center = CGPoint(x: rect.minX - 10, y: rect.maxY)
            let radius: CGFloat = rect.width * 0.85
            
            path.addArc(
                center: center,
                radius: radius,
                startAngle: .degrees(-90),
                endAngle: .degrees(0),
                clockwise: false
            )
            
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
            
            return path
        }
    }
    private func menuRow(item: (String, String)) -> some View {
        HStack(spacing: 16) {
            Image(systemName: item.1)
                .foregroundColor(settings.accentColor.color)
                .frame(width: 24)

            Text(item.0)
                .foregroundColor(.primary)
                .font(.system(size: 15))

            Spacer()

            if item.0 == "PDF Tools" || item.0 == "Settings" {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.gray.opacity(0.5))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
//        .background(Color(.systemGray6))
        .background(Color(.systemBackground))
    }

    private func handleMenuTap(_ itemName: String) {
        switch itemName {
        case "Settings":
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                showSettings = true
            }
        case "Share App":
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                showShareApp = true
            }
        case "PDF Tools":
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                showPDFTools = true
            }
        case "PDF Editor":
            showFavorites = false
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
        case "Favourites":
            showFavorites = true
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
            
        case "Contact Us":
            let email = "suport.docflow@gmail.com"
            if let url = URL(string: "mailto:\(email)") {
                UIApplication.shared.open(url)
            }
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
            
        case "Privacy Policy":
            if let url = URL(string: "https://pdfeditora1.blogspot.com/") {
                UIApplication.shared.open(url)
            }
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
            
        default:
            withAnimation(.easeInOut(duration: 0.25)) { isShowing = false }
        }
    }
}
