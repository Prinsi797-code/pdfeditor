import SwiftUI

struct SettingsView: View {

    // MARK: - Environment
    @EnvironmentObject var settings: SettingsModel
    @Environment(\.openURL) private var openURL

    // MARK: - Local State
    @State private var selectedTab    : SettingsTab = .appearance
    @State private var showShareSheet : Bool        = false
    @State private var isBannerVisible: Bool        = false

    // MARK: - Tab Enum
    enum SettingsTab: String, CaseIterable {
        case appearance = "Appearance"
        case about      = "About"

        var icon: String {
            switch self {
            case .appearance: return "paintbrush.fill"
            case .about:      return "info.circle.fill"
            }
        }
    }

    // MARK: - Body
    var body: some View {
        VStack(spacing: 0) {
            tabBar

            if selectedTab == .appearance {
                appearanceTab
            } else {
                aboutTab
            }

            if isBannerVisible {
                SettingsBannerAdView()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [
                "Check out PDF Editor app! 📄",
                "https://apps.apple.com/app/doc-flow-scanner-pdf-editor/id6766465793"
            ])
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation { isBannerVisible = true }
            }
            AnalyticsManager.shared.logScreen("settings_screen")
        }
        .onDisappear {
            isBannerVisible = false
        }
    }

    // MARK: - Tab Bar
    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(SettingsTab.allCases, id: \.self) { tab in
                Button { selectedTab = tab
                    AnalyticsManager.shared.logEvent("settings_tab_switched", params: [
                            "tab": tab.rawValue
                        ])
                } label: {
                    VStack(spacing: 4) {
//                        Image(systemName: tab.icon).font(.system(size: 18))
//                        Text(tab.rawValue).font(.system(size: 12, weight: .medium))
                        Image(systemName: tab.icon).font(.system(size: DS.iconSize(.navBar)))
                        Text(tab.rawValue).adaptiveFont(.caption, weight: .medium)

                    }
                    .foregroundColor(selectedTab == tab ? settings.accentColor.color : .gray)
                    .frame(maxWidth: .infinity)
//                    .padding(.vertical, 10)
                    .padding(.vertical, DS.spacing(.sm))
                    .overlay(
                        Rectangle()
                            .fill(selectedTab == tab ? settings.accentColor.color : Color.clear)
                            .frame(height: 2),
                        alignment: .bottom
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .bottom)
    }

    // MARK: - Appearance Tab
    private var appearanceTab: some View {
        List {
            Section(header: Text("Theme")) {
                Picker("", selection: Binding(
                    get: { settings.theme },
                    set: { settings.setTheme($0) }
                )) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section(header: Text("App Color")) {
                LazyVGrid(
//                    columns: Array(repeating: GridItem(.flexible()), count: 4),
                    columns: Array(repeating: GridItem(.flexible()), count: DS.isIPad ? 8 : 4),
                    spacing: 12
                ) {
                    ForEach(AppAccentColor.allCases, id: \.self) { accent in
                        Button { settings.setAccentColor(accent) } label: {
                            ZStack {
                                Circle()
                                    .fill(accent.color)
//                                    .frame(width: 44, height: 44)
                                    .frame(width: DS.isIPad ? 60 : 44, height: DS.isIPad ? 60 : 44)
                                if settings.accentColor == accent {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.white)
//                                        .font(.system(size: 16, weight: .bold))
                                        .font(.system(size: DS.iconSize(.navBar), weight: .bold))
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 6)
            }

            Section(header: Text("Preview")) {
//                HStack(spacing: 14)
                HStack(spacing: DS.spacing(.md)){
                    RoundedRectangle(cornerRadius: 10)
                        .fill(settings.accentColor.color)
//                        .frame(width: 44, height: 44)
                        .frame(width: DS.isIPad ? 60 : 44, height: DS.isIPad ? 60 : 44)
                        .overlay(
                            Image(systemName: "doc.viewfinder")
                                .foregroundColor(.white)
//                                .font(.system(size: 20))
                                .font(.system(size: DS.iconSize(.listRow)))
                        )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("PDF Editor")
                            .foregroundColor(settings.accentColor.color)
//                            .font(.system(size: 16, weight: .semibold))
                            .adaptiveFont(.headline, weight: .semibold)
                        Text("Theme: \(settings.theme.rawValue)")
//                            .font(.caption)
                            .adaptiveFont(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.insetGrouped)
        .preferredColorScheme(settings.theme.colorScheme)
    }

    // MARK: - About Tab
    private var aboutTab: some View {
        List {
            Section {
//                HStack(spacing: 14)
                HStack(spacing: DS.spacing(.md)){
                    Image("logo")
                        .resizable()
                        .scaledToFill()
//                        .frame(width: 54, height: 54)
                        .frame(width: DS.isIPad ? 76 : 54, height: DS.isIPad ? 76 : 54)
//                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .cornerRadius(DS.isIPad ? 18 : 12)
                        .clipped()
                    VStack(alignment: .leading, spacing: 3) {
                        Text("PDF Editor").adaptiveFont(.headline, weight: .bold)

                        Text("Version 1.0.2").adaptiveFont(.caption).foregroundColor(.gray)
                    }
                }
                .padding(.vertical, 6)
            }

            Section(header: Text("Support")) {
                Button { showShareSheet = true } label: {
                    Label {
                        Text("Share App").foregroundColor(.primary)
                    } icon: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(settings.accentColor.color)
                    }
                }
                Button {
                    if let url = URL(string: "https://apps.apple.com/app/doc-flow-scanner-pdf-editor/id6766465793") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label {
                        Text("Rate Us").foregroundColor(.primary)
                    } icon: {
                        Image(systemName: "star.fill")
                            .foregroundColor(settings.accentColor.color)
                    }
                }
                Button {
                    if let url = URL(string: "https://pdfeditora1.blogspot.com/") {
                        openURL(url)
                    }
                } label: {
                    Label {
                        Text("Privacy Policy").foregroundColor(.primary)
                    } icon: {
                        Image(systemName: "lock.shield.fill")
                            .foregroundColor(settings.accentColor.color)
                    }
                }
                Button {
                    if let url = URL(string: "mailto:suport.docflow@gmail.com") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label {
                        Text("Contact Us").foregroundColor(.primary)
                    } icon: {
                        Image(systemName: "envelope.fill")
                            .foregroundColor(settings.accentColor.color)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
