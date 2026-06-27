import SwiftUI
import DotLottie

struct FolderDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var vm: DocScannerViewModel
    @StateObject private var fvm = FolderDetailViewModel()
    @StateObject private var interLoader = InterstitialAdLoader()
    @EnvironmentObject var settings: SettingsModel

    var folder: DocFolder

    var currentFolder: DocFolder {
        vm.folders.first { $0.id == folder.id } ?? folder
    }

    var body: some View {
        VStack(spacing: 0) {
            if fvm.isSelectMode {
                selectModeBar
            }
            Group {
                if fvm.viewStyle == .list {
                    listView
                } else {
                    gridView
                }
            }
            FoldersNativeAdView()
        }
        .navigationTitle(fvm.navigationTitle(for: currentFolder))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar { toolbarItems }
        .onAppear {
            ScreenInterAd.folders.load(using: interLoader) {
                dismiss()
            }
        }
        .fullScreenCover(isPresented: $fvm.showCamera) {
            CameraView().environmentObject(vm)
        }
        .alert("Rename Document", isPresented: Binding(
            get: { fvm.showRenameDoc != nil },
            set: { if !$0 { fvm.showRenameDoc = nil } }
        )) {
            TextField("Name", text: $fvm.renameText)
            Button("Rename") { fvm.confirmRename(in: currentFolder, using: vm) }
            Button("Cancel", role: .cancel) { fvm.showRenameDoc = nil }
        }
        .alert("Delete \(fvm.selectedDocIDs.count) Document(s)?",
               isPresented: $fvm.showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                fvm.deleteSelectedDocs(from: currentFolder, using: vm)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
        .overlay(
            Group {
                if currentFolder.documents.isEmpty { emptyState }
            }
        )
        .background(navLinkBackground)
        .sheet(isPresented: $fvm.showUnlockSheet) { unlockSheet }
    }

    // MARK: - Select Mode Bar
    var selectModeBar: some View {
        HStack {
            Button(action: { fvm.toggleSelectAll(in: currentFolder) }) {
                Text(fvm.selectedDocIDs.count == currentFolder.documents.count
                     ? "Deselect All" : "Select All")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.red)
            }
            Spacer()
            Button(action: {
                guard !fvm.selectedDocIDs.isEmpty else { return }
                fvm.showDeleteConfirm = true
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "trash")
                    Text("Delete (\(fvm.selectedDocIDs.count))")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(fvm.selectedDocIDs.isEmpty ? .gray : .red)
            }
            .disabled(fvm.selectedDocIDs.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground))
        .overlay(Divider(), alignment: .bottom)
    }

    // MARK: - List View
    var listView: some View {
        List {
            ForEach(currentFolder.documents) { doc in
                listRow(doc: doc)
                    .listRowSeparator(.hidden)
                    .onLongPressGesture {
                        if !fvm.isSelectMode { fvm.enterSelectMode(for: doc) }
                    }
                    .listRowBackground(
                        fvm.selectedDocIDs.contains(doc.id)
                        ? Color.red.opacity(0.08)
                        : Color(.systemBackground)
                    )
                    .animation(.easeInOut(duration: 0.15), value: fvm.selectedDocIDs)
            }
        }
        .listStyle(.plain)
    }

    @ViewBuilder
    
    // MARK: - Nav Link Background
    private var navLinkBackground: some View {
        NavigationLink(
            destination: navDestination,
            isActive: Binding(
                get: { fvm.unlockedDoc != nil },
                set: { if !$0 { fvm.unlockedDoc = nil } }
            )
        ) { EmptyView() }
    }

    @ViewBuilder
    private var navDestination: some View {
        if let doc = fvm.unlockedDoc {
            DocumentViewerView(document: doc, folder: currentFolder)
                .environmentObject(vm)
        }
    }

    // MARK: - Unlock Sheet
    @ViewBuilder
    private var unlockSheet: some View {
        if let doc = fvm.pendingUnlockDoc {
            UnlockDocumentSheet(
                docName:   doc.name,
                docID:     doc.id.uuidString,
                onSuccess: { fvm.unlockSuccess() },
                onCancel:  { fvm.unlockFailed()  }
            )
            .environmentObject(settings)
        }
    }
    @ViewBuilder
    private func listRow(doc: ScannedDocument) -> some View {
        if fvm.isSelectMode {
            HStack(spacing: 0) {
                Button(action: { fvm.toggleSelection(doc) }) {
                    Image(systemName: fvm.selectedDocIDs.contains(doc.id)
                          ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundColor(fvm.selectedDocIDs.contains(doc.id) ? .red : .gray)
                }
                .buttonStyle(.plain)
                .padding(.trailing, 10)

                docRowCell(doc: doc)
                    .contentShape(Rectangle())
                    .onTapGesture { fvm.toggleSelection(doc) }
            }
        } else {
            docRowCell(doc: doc)
                .contentShape(Rectangle())
                .onTapGesture { fvm.handleDocTap(doc) }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        vm.deleteDocument(doc, from: currentFolder)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    Button {
                        fvm.startRename(doc: doc)
                    } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    .tint(.orange)
                }
        }
    }

    private func docRowCell(doc: ScannedDocument) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 48, height: 60)

                if PasswordManager.isProtected(docID: doc.id.uuidString) {
                    if let thumb = doc.thumbnail(at: 0) {
                        Image(uiImage: thumb)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 48, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .blur(radius: 6)
                    }
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.black.opacity(0.45))
                        .frame(width: 48, height: 60)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.white)
                } else if let thumb = doc.thumbnail(at: 0) {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                } else {
                    Image(systemName: "doc.fill")
                        .foregroundColor(.gray)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(doc.name)
                        .font(.system(size: 15, weight: .medium))
                        .lineLimit(1)
                    if PasswordManager.isProtected(docID: doc.id.uuidString) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                Text("\(doc.pageCount) page\(doc.pageCount == 1 ? "" : "s")  •  \(doc.formattedDate)")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    // MARK: - Grid View
    var gridView: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: 12
            ) {
                ForEach(currentFolder.documents, id: \.id) { doc in
                    ZStack(alignment: .topTrailing) {
                        Group {
                            if fvm.isSelectMode {
                                gridCell(doc: doc)
                                    .onTapGesture { fvm.toggleSelection(doc) }
                            } else {
                                Button(action: { fvm.handleDocTap(doc) }) {
                                    gridCell(doc: doc)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        if fvm.isSelectMode {
                            Image(systemName: fvm.selectedDocIDs.contains(doc.id)
                                  ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22))
                                .foregroundColor(
                                    fvm.selectedDocIDs.contains(doc.id) ? .red : .white
                                )
                                .shadow(color: .black.opacity(0.3), radius: 2)
                                .padding(6)
                        }
                    }
                    .onLongPressGesture {
                        if !fvm.isSelectMode { fvm.enterSelectMode(for: doc) }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(
                                fvm.selectedDocIDs.contains(doc.id) ? Color.red : Color.clear,
                                lineWidth: 2.5
                            )
                    )
                    .animation(.easeInOut(duration: 0.15), value: fvm.selectedDocIDs)
                }
            }
            .padding()
        }
    }

    func gridCell(doc: ScannedDocument) -> some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.secondarySystemBackground))
                    .frame(height: 140)

                if PasswordManager.isProtected(docID: doc.id.uuidString) {
                    if let firstPage = doc.thumbnail(at: 0) {
                        Image(uiImage: firstPage)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 140)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .blur(radius: 8)
                    }
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.black.opacity(0.5))
                        .frame(height: 140)
                    VStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white)
                        Text("Locked")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                    }
                } else if let firstPage = doc.thumbnail(at: 0) {
                    Image(uiImage: firstPage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 140)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    Image(systemName: "doc.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                }
            }
            HStack(spacing: 4) {
                Text(doc.name)
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                if PasswordManager.isProtected(docID: doc.id.uuidString) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
            Text("\(doc.pageCount) pages")
                .font(.system(size: 11))
                .foregroundColor(.gray)
        }
        .padding(8)
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.05), radius: 4)
    }

    // MARK: - Empty State
    var emptyState: some View {
        VStack(spacing: 15) {
            LottieView(filename: "DocScan")
                .frame(width: 300, height: 200)
            Button(action: { fvm.showCamera = true }) {
                Text("Scan First Document")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 25)
                    .padding(.vertical, 15)
                    .background(
                        LinearGradient(
                            colors: [settings.accentColor.color,
                                     settings.accentColor.color.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .cornerRadius(50)
            }
        }
        .offset(y: -60)
    }

    // MARK: - Toolbar
    @ToolbarContentBuilder
    var toolbarItems: some ToolbarContent {
        
        ToolbarItem(placement: .navigationBarLeading) {
            Button(action: {
                ScreenInterAd.folders.handleBack(using: interLoader, dismiss: dismiss)
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
//                    Text("Back")
                }
            }
        }

        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 16) {
                if fvm.isSelectMode {
                    Button("Cancel") { fvm.cancelSelectMode() }
                        .foregroundColor(.red)
                } else {
                    Button(action: { fvm.showCamera = true }) {
                        Image(systemName: "camera.viewfinder")
                    }
                    Button(action: { fvm.toggleViewStyle() }) {
                        Image(systemName: fvm.viewStyleIcon)
                    }
                }
            }
        }
    }
}
