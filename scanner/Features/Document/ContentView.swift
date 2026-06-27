//
//  ContentView.swift
//  scanner
//
//  Created by Hevin Technoweb on 01/05/26.
//
import SwiftUI

struct ContentView: View {

    // MARK: - Environment & State Objects
    @EnvironmentObject var settings: SettingsModel
    @StateObject private var vm  = DocScannerViewModel()
    @StateObject private var cvm = ContentViewModel()
    @StateObject private var settingsInterLoader = InterstitialAdLoader()
    @StateObject private var pdfInterLoader = InterstitialAdLoader()

    @Environment(\.colorScheme) var colorScheme

    // MARK: - Local State
    @State private var showPDFTools  = false
    @State private var showFavorites = false
    @State private var showSettings  = false
    @State private var showPhotoOnly = false

    // MARK: - Body
    var body: some View {
        NavigationView {
            ZStack(alignment: .leading) {
                mainContent
                
                if cvm.showSideMenu {
                    Color.black
                        .opacity(0.4)
                        .ignoresSafeArea()
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                cvm.showSideMenu = false
                            }
                        }
                        .transition(.opacity)
                        .zIndex(9)
                }


                if cvm.showSideMenu {
                    SideMenuView(
                        isShowing: $cvm.showSideMenu,
                        showPDFTools: $showPDFTools,
                        showFavorites: $showFavorites,
                        showSettings: $showSettings
                    )
                    .transition(.move(edge: .leading))
                    .zIndex(10)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .animation(.easeInOut(duration: 0.25), value: cvm.showSideMenu)
            .toolbar { toolbarContent }
        }
        .navigationViewStyle(.stack)
        .environmentObject(vm)

        // PDF Tools
        .fullScreenCover(isPresented: $showPDFTools) {
            NavigationView {
                PDFToolsView()
                    .environmentObject(vm)
                    .environmentObject(settings)
                    .navigationBarItems(leading: backButton)
            }
            .onAppear {
                ScreenInterAd.pdfTools.load(using: pdfInterLoader)
            }
            .onDisappear {
                if pdfInterLoader.isAdReady,
                   let vc = UIApplication.shared
                    .connectedScenes
                    .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
                    .first {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        pdfInterLoader.show(from: vc)
                    }
                }
            }
        }

        // Photo Only — Gallery direct, no camera
        .fullScreenCover(isPresented: $showPhotoOnly) {
            PhotoOnlyView()
                .environmentObject(vm)
                .environmentObject(settings)
        }

        // Settings
        .fullScreenCover(isPresented: $showSettings) {
            NavigationView {
                SettingsView()
                    .environmentObject(settings)
                    .navigationTitle("Settings")
                    .navigationBarTitleDisplayMode(.inline)
                    .navigationBarBackButtonHidden(true)
                    .navigationBarItems(leading: Button {
                        ScreenInterAd.settings.handleBack(using: settingsInterLoader) {
                            showSettings = false
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                    })
            }
            .environmentObject(settings)
            .onAppear {
                ScreenInterAd.settings.load(using: settingsInterLoader) {
                    showSettings = false
                }
            }
        }
    }

    // MARK: - Back Button
    private var backButton: some View {
        Button {
            showPDFTools = false
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.primary)
        }
    }

    // MARK: - Main Content
    private var mainContent: some View {
        VStack(spacing: 0) {
            if cvm.showSearch {
                searchResultsView
            } else {
                folderListView
            }
        }
        .background(Color(.systemBackground))
        .fullScreenCover(isPresented: $vm.showCamera) {
            CameraView().environmentObject(vm)
        }
        .alert("New Folder", isPresented: $cvm.showAddFolder) {
            TextField("Folder name", text: $cvm.newFolderName)
            Button("Create")               { cvm.createFolder(using: vm) }
            Button("Cancel", role: .cancel) { cvm.newFolderName = "" }
        }
        .alert("Rename Folder", isPresented: Binding<Bool>(
            get: { cvm.folderToRename != nil },
            set: { if !$0 { cvm.folderToRename = nil } }
        )) {
            TextField("Folder name", text: $cvm.renameText)
            Button("Rename") { cvm.confirmRename(using: vm) }
            Button("Cancel", role: .cancel) { cvm.folderToRename = nil }
        }
    }

    // MARK: - Folder List
    private var folderListView: some View {
        let folders = showFavorites
            ? vm.folders.filter { $0.isFavorite }
            : vm.folders

        return VStack(spacing: 0) {
            if !showFavorites {
                BannerView(onScanNow: { showPDFTools = true })
                    .environmentObject(settings)
                    .id("banner-\(showFavorites)")
            }

            List {
                ForEach(Array(folders.enumerated()), id: \.element.id) { _, folder in
                    ZStack(alignment: .trailing) {
                        NavigationLink(
                            destination: FolderDetailView(folder: folder).environmentObject(vm)
                        ) { EmptyView() }
                        .opacity(0)

                        HStack(spacing: 0) {
                            FolderRowView(folder: folder)

                            if folder.isFavorite {
                                Image(systemName: "heart.fill")
                                    .foregroundColor(.red)
                                    .font(.system(size: 13))
                                    .padding(.trailing, 6)
                            }

                            Button {
                                cvm.folderForOptions  = folder
                                cvm.showFolderOptions = true
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 16))
                                    .foregroundColor(.gray)
                                    .frame(width: 40, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .confirmationDialog(
                                "",
                                isPresented: Binding<Bool>(
                                    get: { cvm.showFolderOptions && cvm.folderForOptions?.id == folder.id },
                                    set: { if !$0 { cvm.showFolderOptions = false } }
                                ),
                                presenting: cvm.folderForOptions
                            ) { f in
                                Button(f.isFavorite ? "Remove Favourite" : "Add Favourite") {
                                    vm.toggleFavorite(f)
                                }
                                Button("Rename") {
                                    cvm.folderToRename = f
                                    cvm.renameText     = f.name
                                }
                                Button("Delete", role: .destructive) {
                                    cvm.deleteFolder(f, using: vm)
                                }
                                Button("Cancel", role: .cancel) {}
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 8))
                    .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .overlay {
                if folders.isEmpty { emptyState }
            }
            .overlay(alignment: .bottomTrailing) { scanFAB }

            if showFavorites {
                FavoritesBannerAdView()
                    .id("fav-banner-\(showFavorites)")
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 15) {
            LottieView(filename: "EmptyBoxAnimation")
                .frame(width: 300, height: 200)

            Text(showFavorites ? "No favourite folders" : "No folders yet")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.white)
                .padding(.horizontal, 25)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [
                            settings.accentColor.color,
                            settings.accentColor.color.opacity(0.7)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(50)
        }
        .offset(y: -50)
    }

    // MARK: - Search Results
    private var searchResultsView: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundColor(.gray)
                TextField("Search documents...", text: $cvm.searchQuery)
                    .textFieldStyle(.plain)
                Button("Cancel") { cvm.cancelSearch() }
                    .foregroundColor(.blue)
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))

            let results = vm.searchDocuments(query: cvm.searchQuery)

            if results.isEmpty && !cvm.searchQuery.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    Text("No results for \"\(cvm.searchQuery)\"")
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(results, id: \.id) { doc in
                    let parentFolder = vm.folders.first(where: { folder in
                        folder.documents.contains(where: { $0.id == doc.id })
                    })

                    ZStack(alignment: .leading) {
                        if let folder = parentFolder {
                            NavigationLink(
                                destination: FolderDetailView(folder: folder)
                                    .environmentObject(vm)
                            ) { EmptyView() }
                            .opacity(0)
                        }

                        HStack(spacing: 14) {
                            Image(systemName: "doc.fill").foregroundColor(.blue)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(doc.name).font(.system(size: 15, weight: .medium))
                                Text("\(doc.pageCount) pages · \(doc.formattedDate)")
                                    .font(.system(size: 12))
                                    .foregroundColor(.gray)
                                if let folder = parentFolder {
                                    Text("📁 \(folder.name)")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.plain)
            }
        }
    }

    // MARK: - Scan FAB
    private var scanFAB: some View {
        Button { showPhotoOnly = true } label: {
//            HStack(spacing: 8) {
//                Image(systemName: "photo.fill")
//                    .foregroundColor(.white)
//                    .font(.system(size: 18))
//            }
//            .padding(.horizontal, 20)
//            .padding(.vertical, 14)
//            .background(
//                LinearGradient(
//                    colors: [
//                        settings.accentColor.color,
//                        settings.accentColor.color.opacity(0.7)
//                   ],
//                    startPoint: .topLeading,
//                    endPoint: .bottomTrailing
//                )
//            )
//            .cornerRadius(30)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 30)
        .shadow(color: settings.accentColor.color.opacity(0.3), radius: 8, x: 0, y: 4)
    }

    // MARK: - Toolbar
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            if !cvm.showSideMenu {
                Button { cvm.openSideMenu() } label: {
                    Image(systemName: "line.3.horizontal")
                }
            }
        }

        ToolbarItem(placement: .principal) {
            if !cvm.showSideMenu {
                Text(showFavorites ? "Favourites ❤️" : "PDF Editor")
                    .font(.headline)
            }
        }

        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 16) {
                Button { cvm.toggleSearch() } label: {
                    Image(systemName: "magnifyingglass").foregroundColor(.primary)
                }

                if cvm.showSideMenu {
                    Button { cvm.closeSideMenu() } label: {
                        Image(systemName: "ellipsis").foregroundColor(.primary)
                    }
                } else {
                    Menu {
                        Button { cvm.showAddFolder = true } label: {
                            Label("New Folder", systemImage: "folder.badge.plus")
                        }
                        Button { showPhotoOnly = true } label: {   // ✅ showPhotoOnly
                            Label("Import Photos", systemImage: "photo.on.rectangle")
                        }
                    } label: {
                        Image(systemName: "ellipsis").foregroundColor(.primary)
                    }
                }
            }
        }
    }
}
